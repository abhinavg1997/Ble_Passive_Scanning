import 'package:universal_ble/universal_ble.dart';

class ScanDevice {
  final int? id;
  final DateTime timestamp;
  final String deviceId;
  final String? name;
  final int rssi;

  ScanDevice({
    this.id,
    required this.timestamp,
    required this.deviceId,
    this.name,
    required this.rssi,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'deviceId': deviceId,
      'name': name,
      'rssi': rssi,
    };
  }

  factory ScanDevice.fromBleDevice({
    required BleDevice device,
    required DateTime timestamp,
    required int rssi,
  }) {
    return ScanDevice(
      timestamp: timestamp,
      deviceId: device.deviceId,
      name: device.name,
      rssi: device.rssi!,
    );
  }

  factory ScanDevice.fromMap(Map<String, dynamic> map) {
    return ScanDevice(
      id: map['id'] as int?,
      timestamp: DateTime.parse(map['timestamp'] as String),
      deviceId: map['deviceId'] as String,
      name: map['name'] as String?,
      rssi: map['rssi'] as int,
    );
  }

  @override
  String toString() {
    return 'ScanDevice(id: $id, '
        'timestamp: ${timestamp.toIso8601String()}, '
        'deviceId: $deviceId, name: $name, rssi: $rssi)';
  }
}
