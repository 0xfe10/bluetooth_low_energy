import 'dart:async';

import 'package:bluetooth_low_energy_darwin/src/api.g.dart';
import 'package:bluetooth_low_energy_darwin/src/central_manager_impl.dart';
import 'package:bluetooth_low_energy_darwin/src/gatt_impl.dart';
import 'package:bluetooth_low_energy_platform_interface/bluetooth_low_energy_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Peripheral implements Peripheral {
  @override
  final uuid = UUID.fromString('c72e1cd2-2be1-411f-8dc9-1bead4fbb8a3');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Batch cancellation and failure report bytes handed to CoreBluetooth',
    () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const prefix =
          'dev.flutter.pigeon.bluetooth_low_energy_darwin.CentralManagerHostApi';
      BasicMessageChannel<Object?> channel(String name) => BasicMessageChannel(
        '$prefix.$name',
        CentralManagerHostApi.pigeonChannelCodec,
      );
      final initialize = channel('initialize');
      final state = channel('getState');
      final write = channel('writeWithoutResponseBatch');
      final cancel = channel('cancelWriteWithoutResponseBatch');
      final started = Completer<Object?>();
      final reply = Completer<List<Object?>>();
      final peripheral = _Peripheral();
      final characteristic = GATTCharacteristicImpl(
        uuid: UUID.fromString('ff02'),
        hashCode: 13,
        properties: [GATTCharacteristicProperty.writeWithoutResponse],
        descriptors: [],
      );
      final data = Uint8List.fromList([1, 2, 3, 4, 5]);
      messenger.setMockDecodedMessageHandler(initialize, (_) async => [null]);
      messenger.setMockDecodedMessageHandler(
        state,
        (_) async => [BluetoothLowEnergyStateArgs.poweredOn],
      );
      messenger.setMockDecodedMessageHandler(write, (message) {
        started.complete(message);
        return reply.future;
      });
      messenger.setMockDecodedMessageHandler(cancel, (message) async {
        expect(message, [peripheral.uuid.toString(), 31]);
        reply.complete([2]);
        return [null];
      });
      addTearDown(() {
        for (final endpoint in [initialize, state, write, cancel]) {
          messenger.setMockDecodedMessageHandler(endpoint, null);
        }
      });

      final manager = CentralManagerImpl();
      final pending = manager.writeWithoutResponseBatch(
        peripheral,
        characteristic,
        value: data,
        packetSize: 2,
        batchId: 31,
      );
      expect(await started.future, [
        peripheral.uuid.toString(),
        13,
        data,
        2,
        31,
      ]);
      await manager.cancelWriteWithoutResponseBatch(peripheral, batchId: 31);
      expect(await pending, 2);

      messenger.setMockDecodedMessageHandler(
        write,
        (_) async => ['write-batch-failed', 'disconnected', 2],
      );
      await expectLater(
        manager.writeWithoutResponseBatch(
          peripheral,
          characteristic,
          value: data,
          packetSize: 2,
          batchId: 32,
        ),
        throwsA(
          isA<PlatformException>()
              .having((error) => error.code, 'code', 'write-batch-failed')
              .having((error) => error.details, 'committed bytes', 2),
        ),
      );
    },
  );
}
