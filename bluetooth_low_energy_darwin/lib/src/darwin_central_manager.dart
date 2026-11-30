import 'dart:typed_data';

import 'package:bluetooth_low_energy_platform_interface/bluetooth_low_energy_platform_interface.dart';

/// A central manager backed by CoreBluetooth.
abstract interface class DarwinCentralManager implements CentralManager {
  /// Starts discovery, optionally coalescing repeated advertisements.
  ///
  /// When [allowDuplicates] is false, CoreBluetooth controls when a known
  /// peripheral is reported again.
  @override
  Future<void> startDiscovery({
    List<UUID>? serviceUUIDs,
    bool allowDuplicates = true,
  });

  /// Submits [value] in order as write commands of at most [packetSize] bytes.
  ///
  /// CoreBluetooth readiness controls when each packet is submitted. The
  /// result is the number of bytes handed to CoreBluetooth, including after
  /// cancellation. On failure a PlatformException with code
  /// `write-batch-failed` carries that same byte count in `details`.
  /// [batchId] must identify a unique pending batch for the peripheral.
  Future<int> writeWithoutResponseBatch(
    Peripheral peripheral,
    GATTCharacteristic characteristic, {
    required Uint8List value,
    required int packetSize,
    required int batchId,
  });

  /// Stops submitting packets from the given batch.
  Future<void> cancelWriteWithoutResponseBatch(
    Peripheral peripheral, {
    required int batchId,
  });
}
