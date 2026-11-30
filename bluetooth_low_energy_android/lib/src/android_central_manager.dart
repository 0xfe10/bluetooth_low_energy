import 'dart:typed_data';

import 'package:bluetooth_low_energy_platform_interface/bluetooth_low_energy_platform_interface.dart';

/// A central manager backed by Android Bluetooth GATT.
abstract interface class AndroidCentralManager implements CentralManager {
  /// Submits [value] in order as write commands of at most [packetSize] bytes.
  ///
  /// Android GATT completion controls when the next packet starts. Wait for
  /// this operation before running another GATT procedure on the peripheral.
  /// The result is the number of bytes submitted, including when the batch is
  /// cancelled. [batchId] identifies the pending batch for the peripheral.
  Future<int> writeWithoutResponseBatch(
    Peripheral peripheral,
    GATTCharacteristic characteristic, {
    required Uint8List value,
    required int packetSize,
    required int batchId,
  });

  /// Stops the given batch after the outstanding packet completes.
  Future<void> cancelWriteWithoutResponseBatch(
    Peripheral peripheral, {
    required int batchId,
  });
}
