import 'package:universal_ble/universal_ble.dart';

class BleService {
  bool _isScanning = false;

  /// Returns the current scanning state
  bool get isScanning => _isScanning;

  /// Exposes the BLE scan results stream
  Stream<BleDevice> get scanStream => UniversalBle.scanStream;

  /// Starts BLE scanning with the specified timeout and optional filter
  Future<void> startScan({
    required Duration timeout,
    ScanFilter? scanFilter,
  }) async {
    // If already scanning, stop the current scan first
    if (_isScanning) {
      await stopScan();
    }

    // Configure the timeout
    UniversalBle.timeout = timeout;

    // Update scanning state
    _isScanning = true;

    try {
      // Start the scan with optional filter
      await UniversalBle.startScan(scanFilter: scanFilter);
    } catch (e) {
      // If scan fails to start, update state
      _isScanning = false;
      rethrow;
    }
  }

  /// Stops the current BLE scan
  Future<void> stopScan() async {
    if (!_isScanning) {
      return; // Nothing to stop
    }

    try {
      await UniversalBle.stopScan();
    } finally {
      // Always update state, even if stop fails
      _isScanning = false;
    }
  }

  /// Cleanup resources
  void dispose() {
    if (_isScanning) {
      UniversalBle.stopScan();
      _isScanning = false;
    }
    // Reset timeout to null when disposing
    UniversalBle.timeout = null;
  }
}
