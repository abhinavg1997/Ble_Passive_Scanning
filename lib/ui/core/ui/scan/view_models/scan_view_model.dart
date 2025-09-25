import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:universal_ble/universal_ble.dart';
import 'package:ble_passive_sensing/data/repositories/ble_repository.dart';
import 'package:ble_passive_sensing/data/services/permission_service.dart';
import 'package:ble_passive_sensing/data/repositories/scan_repository.dart';

class ScanViewModel extends ChangeNotifier {
  final BleRepository _bleRepository;
  StreamSubscription<BleDevice>? _scanSubscription;
  ScanRepository? _scanRepository;

  final List<BleDevice> _devices = [];
  bool _isScanning = false;
  String? _errorMessage;
  bool _isSaving = false;

  /// Constructor with dependency injection
  ScanViewModel(this._bleRepository);

  /// Exposed device list for UI
  List<BleDevice> get devices => List.unmodifiable(_devices);

  /// Current scanning state
  bool get isScanning => _isScanning;

  /// Error message if any
  String? get errorMessage => _errorMessage;

  /// Whether scan results are being saved
  bool get isSaving => _isSaving;

  void setScanRepository(ScanRepository repository) {
    _scanRepository = repository;
  }

  /// Starts BLE scanning with permission check and default 10 second timeout
  Future<void> startScan({Duration? timeout, ScanFilter? scanFilter}) async {
    // Clear any previous error
    _errorMessage = null;

    // Check if already scanning
    if (_isScanning) {
      _errorMessage = "Already scanning";
      notifyListeners();
      return;
    }

    try {
      // Check permissions using the PermissionService
      bool hasPermissions = await PermissionService.hasAllBlePermissions();

      if (!hasPermissions) {
        // Request permissions if not granted
        final statuses = await PermissionService.requestBlePermissions();

        // Check if permissions were granted after request
        hasPermissions = statuses.values.every((status) => status.isGranted);

        if (!hasPermissions) {
          // Check if any permission is permanently denied
          if (await PermissionService.hasPermissionsPermanentlyDenied()) {
            _errorMessage =
                "Bluetooth permissions are permanently denied. Please enable them in Settings.";
            // Optionally open settings
            // await PermissionService.openSettings();
          } else {
            _errorMessage =
                "Bluetooth permissions are required to scan for devices";
          }
          notifyListeners();
          return;
        }
      }

      // Check if location service is enabled (required for BLE on Android)
      if (!await PermissionService.isLocationServiceEnabled()) {
        _errorMessage =
            "Location services must be enabled for Bluetooth scanning";
        notifyListeners();
        return;
      }

      // Clear the list when starting a new scan
      _devices.clear();
      _isScanning = true;
      notifyListeners();

      // Subscribe to scan stream
      _scanSubscription?.cancel();
      _scanSubscription = _bleRepository.scanStream.listen(
        (device) {
          _handleDeviceDiscovered(device);
        },
        onError: (error) {
          _errorMessage = error.toString();
          _isScanning = false;
          notifyListeners();
        },
      );

      // Start scanning with repository
      await _bleRepository.startScanning(
        timeout: timeout ?? const Duration(seconds: 10),
        scanFilter: scanFilter,
      );

      // Auto-stop after timeout
      Future.delayed(timeout ?? const Duration(seconds: 10), () {
        if (_isScanning) {
          stopScan();
        }
      });
    } catch (e) {
      _errorMessage = e.toString();
      _isScanning = false;
      _scanSubscription?.cancel();
      notifyListeners();
    }
  }

  /// Stops the current scan
  Future<void> stopScan() async {
    if (!_isScanning) {
      return;
    }

    try {
      await _bleRepository.stopScanning();
      _scanSubscription?.cancel();
      _scanSubscription = null;

      await _saveScanResults();
    } finally {
      _isScanning = false;
      notifyListeners();
    }
  }

  /// Save scan results to the database
  Future<void> _saveScanResults() async {
    if (_scanRepository == null) {
      debugPrint('ScanViewModel: ScanRepository not set, skipping save');
      return;
    }

    if (_devices.isEmpty) {
      debugPrint('ScanViewModel: No devices to save');
      return;
    }

    try {
      _isSaving = true;
      notifyListeners();

      // Filter out devices with null RSSI (shouldn't happen based on your requirement)
      // final devicesToSave = _devices.where((device) => device.rssi != null).toList();

      if (_devices.isEmpty) {
        debugPrint('ScanViewModel: No devices with valid RSSI to save');
        return;
      }

      // Save to database
      await _scanRepository!.saveScan(_devices);

      debugPrint(
        'ScanViewModel: Successfully saved ${_devices.length} devices to database',
      );

      // Optional: Show success message
      // _showSaveSuccess(_devices.length);
    } catch (e) {
      debugPrint('ScanViewModel: Error saving scan results: $e');
      _errorMessage = 'Failed to save scan results: ${e.toString()}';
      notifyListeners();
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Clears the device list
  void clearDevices() {
    _devices.clear();
    _errorMessage = null;
    notifyListeners();
  }

  /// Checks if permissions are granted without requesting them
  Future<bool> checkPermissions() async {
    return await PermissionService.hasAllBlePermissions();
  }

  /// Opens app settings for manual permission grant
  Future<void> openPermissionSettings() async {
    await PermissionService.openSettings();
  }

  /// Handles discovered device with deduplication
  void _handleDeviceDiscovered(BleDevice device) {
    final existingIndex = _devices.indexWhere(
      (d) => d.deviceId == device.deviceId,
    );

    if (existingIndex != -1) {
      // Update existing device
      // Preserve name if new device has null name but existing has a name
      if (device.name == null && _devices[existingIndex].name != null) {
        device.name = _devices[existingIndex].name;
      }
      _devices[existingIndex] = device;
    } else {
      // Add new device
      _devices.add(device);
    }

    notifyListeners();
  }

  @override
  void dispose() {
    _scanSubscription?.cancel();
    _bleRepository.dispose();
    super.dispose();
  }
}
