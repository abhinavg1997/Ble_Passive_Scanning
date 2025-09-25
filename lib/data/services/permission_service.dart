import 'package:permission_handler/permission_handler.dart';

/// Service for handling runtime permissions required for BLE functionality
class PermissionService {
  /// Check if all required BLE permissions are granted
  static Future<bool> hasAllBlePermissions() async {
    final permissions = await _getBlePermissionStatuses();
    return permissions.values.every((status) => status.isGranted);
  }

  /// Request all required BLE permissions
  static Future<Map<Permission, PermissionStatus>>
  requestBlePermissions() async {
    final permissions = _getRequiredBlePermissions();
    return await permissions.request();
  }

  /// Check individual permission status
  static Future<PermissionStatus> checkPermission(Permission permission) async {
    return await permission.status;
  }

  /// Request a single permission
  static Future<PermissionStatus> requestPermission(
    Permission permission,
  ) async {
    return await permission.request();
  }

  /// Check if any required permission is permanently denied
  static Future<bool> hasPermissionsPermanentlyDenied() async {
    final permissions = await _getBlePermissionStatuses();
    return permissions.values.any((status) => status.isPermanentlyDenied);
  }

  /// Open app settings for user to manually grant permissions
  static Future<bool> openSettings() async {
    return await openAppSettings();
  }

  /// Get status of all BLE-related permissions
  static Future<Map<Permission, PermissionStatus>>
  _getBlePermissionStatuses() async {
    final permissions = _getRequiredBlePermissions();
    final statuses = <Permission, PermissionStatus>{};

    for (final permission in permissions) {
      statuses[permission] = await permission.status;
    }

    return statuses;
  }

  /// Get list of required BLE permissions based on Android version
  static List<Permission> _getRequiredBlePermissions() {
    return [
      Permission.bluetooth,
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
      // Permission.location, // Required for BLE scanning on older Android versions
    ];
  }

  /// Check if location services are enabled (required for BLE scanning)
  static Future<bool> isLocationServiceEnabled() async {
    return await Permission.location.serviceStatus.isEnabled;
  }

  /// Get a human-readable description of permission status
  static String getPermissionStatusDescription(PermissionStatus status) {
    switch (status) {
      case PermissionStatus.granted:
        return 'Permission granted';
      case PermissionStatus.denied:
        return 'Permission denied';
      case PermissionStatus.restricted:
        return 'Permission restricted by system';
      case PermissionStatus.limited:
        return 'Permission granted with limitations';
      case PermissionStatus.permanentlyDenied:
        return 'Permission permanently denied';
      case PermissionStatus.provisional:
        return 'Permission provisionally granted';
    }
  }

  /// Get detailed permission status information
  static Future<Map<String, dynamic>> getDetailedPermissionInfo() async {
    final permissions = await _getBlePermissionStatuses();
    final locationServiceEnabled = await isLocationServiceEnabled();

    return {
      'permissions': permissions.map(
        (permission, status) =>
            MapEntry(permission.toString().split('.').last, {
              'status': status.toString().split('.').last,
              'description': getPermissionStatusDescription(status),
              'isGranted': status.isGranted,
              'isDenied': status.isDenied,
              'isPermanentlyDenied': status.isPermanentlyDenied,
            }),
      ),
      'locationServiceEnabled': locationServiceEnabled,
      'allPermissionsGranted': permissions.values.every(
        (status) => status.isGranted,
      ),
      'hasPermissionsPermanentlyDenied': permissions.values.any(
        (status) => status.isPermanentlyDenied,
      ),
    };
  }

  /// Show rationale for requesting permissions (Android only)
  static Future<bool> shouldShowRequestRationale(Permission permission) async {
    return await permission.shouldShowRequestRationale;
  }

  /// Request permissions with callback handling
  static Future<void> requestPermissionsWithCallbacks({
    required VoidCallback onAllGranted,
    required VoidCallback onSomeGranted,
    required VoidCallback onAllDenied,
    required VoidCallback onPermanentlyDenied,
  }) async {
    final statuses = await requestBlePermissions();
    final grantedCount = statuses.values
        .where((status) => status.isGranted)
        .length;
    final totalCount = statuses.length;
    final hasPermanentlyDenied = statuses.values.any(
      (status) => status.isPermanentlyDenied,
    );

    if (hasPermanentlyDenied) {
      onPermanentlyDenied();
    } else if (grantedCount == totalCount) {
      onAllGranted();
    } else if (grantedCount > 0) {
      onSomeGranted();
    } else {
      onAllDenied();
    }
  }
}

typedef VoidCallback = void Function();
