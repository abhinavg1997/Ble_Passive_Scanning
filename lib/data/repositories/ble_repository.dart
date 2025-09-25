import 'package:universal_ble/universal_ble.dart'
    hide BleService; // Hide BleService to avoid conflicts
//but we are keeping it for the BleDevice type and for the ScanFilter type
import 'package:ble_passive_sensing/data/services/ble_service.dart'; // Update with your app name

class BleRepository {
  final BleService _bleService;

  /// Constructor with dependency injection
  BleRepository(this._bleService);

  /// Exposes the BLE scan results stream from the service
  Stream<BleDevice> get scanStream => _bleService.scanStream;

  /// Returns the current scanning state
  bool get isScanning => _bleService.isScanning;

  /// Starts BLE scanning with the specified timeout and optional filter
  Future<void> startScanning({
    required Duration timeout,
    ScanFilter? scanFilter,
  }) async {
    await _bleService.startScan(timeout: timeout, scanFilter: scanFilter);
  }

  /// Stops the current BLE scan
  Future<void> stopScanning() async {
    await _bleService.stopScan();
  }

  /// Cleanup resources
  void dispose() {
    _bleService.dispose();
  }
}
