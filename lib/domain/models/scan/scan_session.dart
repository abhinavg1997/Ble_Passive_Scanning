class ScanSession {
  final int? id;
  final DateTime timestamp;
  final int deviceCount;
  final double averageRssi;

  ScanSession({
    this.id,
    required this.timestamp,
    required this.deviceCount,
    required this.averageRssi,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'deviceCount': deviceCount,
      'averageRssi': averageRssi,
    };
  }

  factory ScanSession.fromMap(Map<String, dynamic> map) {
    return ScanSession(
      id: map['id'],
      timestamp: DateTime.parse(
        map['timestamp'],
      ), // Parse string back to DateTime
      deviceCount: map['deviceCount'],
      averageRssi: map['averageRssi'].toDouble(), // Ensure it's a double
    );
  }
}
