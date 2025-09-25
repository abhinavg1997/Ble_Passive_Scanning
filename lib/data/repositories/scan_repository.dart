import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import '../services/sqlite_service.dart';
import '/domain/models/scan/scan_session.dart';
import '/domain/models/scan/scan_device.dart';
import 'package:universal_ble/universal_ble.dart';

class ScanRepository {
  final SqliteService _sqliteService = SqliteService.instance;

  // ============= CREATE Operations =============

  /// Save a complete scan (session + devices) in a transaction
  Future<void> saveScan(List<BleDevice> devices) async {
    if (devices.isEmpty) {
      debugPrint('ScanRepository: No devices to save');
      return;
    }

    try {
      final Database db = await _sqliteService.database;
      final DateTime scanTime = DateTime.now();

      await db.transaction((txn) async {
        // Create and insert session
        final session = ScanSession(
          timestamp: scanTime,
          deviceCount: devices.length,
          averageRssi: _calculateAverageRssi(devices),
        );

        await txn.insert(
          'scan_sessions',
          session.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );

        // Insert all devices using batch
        final batch = txn.batch();
        for (final device in devices) {
          final scanDevice = ScanDevice.fromBleDevice(
            device: device,
            rssi: device.rssi!,
            timestamp: scanTime,
          );
          batch.insert(
            'scan_devices',
            scanDevice.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        await batch.commit(noResult: true);
      });

      debugPrint('ScanRepository: Saved scan with ${devices.length} devices');
    } catch (e, stackTrace) {
      debugPrint('ScanRepository: Error saving scan: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // ============= READ Operations =============

  /// Get all scan sessions, ordered by most recent first
  Future<List<ScanSession>> getAllSessions() async {
    try {
      final Database db = await _sqliteService.database;
      final List<Map<String, dynamic>> maps = await db.query(
        'scan_sessions',
        orderBy: 'timestamp DESC',
      );

      final sessions = maps.map((map) => ScanSession.fromMap(map)).toList();
      debugPrint('ScanRepository: Retrieved ${sessions.length} sessions');
      return sessions;
    } catch (e, stackTrace) {
      debugPrint('ScanRepository: Error getting all sessions: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Get sessions with pagination
  Future<List<ScanSession>> getSessionsPaginated({
    required int limit,
    required int offset,
  }) async {
    try {
      final Database db = await _sqliteService.database;
      final List<Map<String, dynamic>> maps = await db.query(
        'scan_sessions',
        orderBy: 'timestamp DESC',
        limit: limit,
        offset: offset,
      );

      final sessions = maps.map((map) => ScanSession.fromMap(map)).toList();
      debugPrint(
        'ScanRepository: Retrieved ${sessions.length} sessions (limit: $limit, offset: $offset)',
      );
      return sessions;
    } catch (e, stackTrace) {
      debugPrint('ScanRepository: Error getting paginated sessions: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Get devices for a specific scan session
  Future<List<ScanDevice>> getDevicesForScan(DateTime timestamp) async {
    try {
      final Database db = await _sqliteService.database;
      final List<Map<String, dynamic>> maps = await db.query(
        'scan_devices',
        where: 'timestamp = ?',
        whereArgs: [timestamp.toIso8601String()],
        orderBy: 'rssi DESC', // Strongest signal first
      );

      final devices = maps.map((map) => ScanDevice.fromMap(map)).toList();
      debugPrint(
        'ScanRepository: Retrieved ${devices.length} devices for timestamp: ${timestamp.toIso8601String()}',
      );
      return devices;
    } catch (e, stackTrace) {
      debugPrint('ScanRepository: Error getting devices for scan: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Get the most recent scan session
  Future<ScanSession?> getLatestSession() async {
    try {
      final Database db = await _sqliteService.database;
      final List<Map<String, dynamic>> maps = await db.query(
        'scan_sessions',
        orderBy: 'timestamp DESC',
        limit: 1,
      );

      if (maps.isEmpty) {
        debugPrint('ScanRepository: No sessions found');
        return null;
      }

      final session = ScanSession.fromMap(maps.first);
      debugPrint(
        'ScanRepository: Retrieved latest session from ${session.timestamp.toIso8601String()}',
      );
      return session;
    } catch (e, stackTrace) {
      debugPrint('ScanRepository: Error getting latest session: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Get sessions within a time range
  Future<List<ScanSession>> getSessionsInRange({
    required DateTime start,
    required DateTime end,
  }) async {
    try {
      final Database db = await _sqliteService.database;
      final List<Map<String, dynamic>> maps = await db.query(
        'scan_sessions',
        where: 'timestamp BETWEEN ? AND ?',
        whereArgs: [start.toIso8601String(), end.toIso8601String()],
        orderBy: 'timestamp DESC',
      );

      final sessions = maps.map((map) => ScanSession.fromMap(map)).toList();
      debugPrint(
        'ScanRepository: Retrieved ${sessions.length} sessions between ${start.toIso8601String()} and ${end.toIso8601String()}',
      );
      return sessions;
    } catch (e, stackTrace) {
      debugPrint('ScanRepository: Error getting sessions in range: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // ============= ANALYTICS Operations =============

  /// Get unique devices across all scans with statistics
  Future<List<Map<String, dynamic>>> getUniqueDevicesStats() async {
    try {
      final Database db = await _sqliteService.database;
      final results = await db.rawQuery('''
        SELECT 
          deviceId,
          name,
          COUNT(*) as seenCount,
          MAX(rssi) as maxRssi,
          MIN(rssi) as minRssi,
          AVG(rssi) as avgRssi,
          MAX(timestamp) as lastSeen
        FROM scan_devices
        GROUP BY deviceId
        ORDER BY seenCount DESC
      ''');

      debugPrint(
        'ScanRepository: Retrieved stats for ${results.length} unique devices',
      );
      return results;
    } catch (e, stackTrace) {
      debugPrint('ScanRepository: Error getting unique devices stats: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Get hourly statistics for the last 24 hours
  Future<List<Map<String, dynamic>>> getHourlyStats() async {
    try {
      final Database db = await _sqliteService.database;
      final DateTime dayAgo = DateTime.now().subtract(Duration(hours: 24));

      final results = await db.rawQuery(
        '''
        SELECT 
          strftime('%Y-%m-%d %H:00:00', timestamp) as hour,
          COUNT(*) as scanCount,
          AVG(deviceCount) as avgDevices,
          AVG(averageRssi) as avgSignal,
          MAX(deviceCount) as maxDevices,
          MIN(deviceCount) as minDevices
        FROM scan_sessions
        WHERE timestamp >= ?
        GROUP BY hour
        ORDER BY hour ASC
      ''',
        [dayAgo.toIso8601String()],
      );

      debugPrint('ScanRepository: Retrieved ${results.length} hourly stats');
      return results;
    } catch (e, stackTrace) {
      debugPrint('ScanRepository: Error getting hourly stats: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Get daily statistics for the last 30 days
  Future<List<Map<String, dynamic>>> getDailyStats() async {
    try {
      final Database db = await _sqliteService.database;
      final DateTime monthAgo = DateTime.now().subtract(Duration(days: 30));

      final results = await db.rawQuery(
        '''
        SELECT 
          DATE(timestamp) as day,
          COUNT(*) as scanCount,
          AVG(deviceCount) as avgDevices,
          AVG(averageRssi) as avgSignal
        FROM scan_sessions
        WHERE timestamp >= ?
        GROUP BY day
        ORDER BY day ASC
      ''',
        [monthAgo.toIso8601String()],
      );

      debugPrint('ScanRepository: Retrieved ${results.length} daily stats');
      return results;
    } catch (e, stackTrace) {
      debugPrint('ScanRepository: Error getting daily stats: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Get a specific device's history
  Future<List<Map<String, dynamic>>> getDeviceHistory(String deviceId) async {
    try {
      final Database db = await _sqliteService.database;
      final results = await db.query(
        'scan_devices',
        where: 'deviceId = ?',
        whereArgs: [deviceId],
        orderBy: 'timestamp DESC',
      );

      debugPrint(
        'ScanRepository: Retrieved ${results.length} history records for device: $deviceId',
      );
      return results;
    } catch (e, stackTrace) {
      debugPrint('ScanRepository: Error getting device history: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // ============= UPDATE Operations =============

  /// Update a device name (useful for naming discovered devices)
  Future<void> updateDeviceName({
    required String deviceId,
    required String newName,
  }) async {
    try {
      final Database db = await _sqliteService.database;
      final rowsAffected = await db.update(
        'scan_devices',
        {'name': newName},
        where: 'deviceId = ?',
        whereArgs: [deviceId],
      );

      debugPrint(
        'ScanRepository: Updated name for device $deviceId, rows affected: $rowsAffected',
      );
    } catch (e, stackTrace) {
      debugPrint('ScanRepository: Error updating device name: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // ============= DELETE Operations =============

  /// Delete a specific scan session and its devices
  Future<void> deleteScan(DateTime timestamp) async {
    try {
      final Database db = await _sqliteService.database;
      final String timestampStr = timestamp.toIso8601String();

      await db.transaction((txn) async {
        final sessionsDeleted = await txn.delete(
          'scan_sessions',
          where: 'timestamp = ?',
          whereArgs: [timestampStr],
        );

        final devicesDeleted = await txn.delete(
          'scan_devices',
          where: 'timestamp = ?',
          whereArgs: [timestampStr],
        );

        debugPrint(
          'ScanRepository: Deleted $sessionsDeleted sessions and $devicesDeleted devices',
        );
      });
    } catch (e, stackTrace) {
      debugPrint('ScanRepository: Error deleting scan: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Delete scans older than a certain date (data retention)
  Future<int> deleteScansOlderThan(DateTime cutoffDate) async {
    try {
      final Database db = await _sqliteService.database;
      final String cutoffString = cutoffDate.toIso8601String();
      int deletedCount = 0;

      await db.transaction((txn) async {
        deletedCount = await txn.delete(
          'scan_sessions',
          where: 'timestamp < ?',
          whereArgs: [cutoffString],
        );

        await txn.delete(
          'scan_devices',
          where: 'timestamp < ?',
          whereArgs: [cutoffString],
        );
      });

      debugPrint('ScanRepository: Deleted $deletedCount old sessions');
      return deletedCount;
    } catch (e, stackTrace) {
      debugPrint('ScanRepository: Error deleting old scans: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Reset all data - clears all tables
  Future<void> resetAllData() async {
    try {
      final Database db = await _sqliteService.database;

      await db.transaction((txn) async {
        await txn.delete('scan_sessions');
        await txn.delete('scan_devices');

        // Reset auto-increment counters
        await txn.execute(
          'DELETE FROM sqlite_sequence WHERE name="scan_sessions"',
        );
        await txn.execute(
          'DELETE FROM sqlite_sequence WHERE name="scan_devices"',
        );
      });

      debugPrint('ScanRepository: All data reset successfully');
    } catch (e, stackTrace) {
      debugPrint('ScanRepository: Error resetting data: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // ============= UTILITY Operations =============

  /// Get total counts for dashboard
  Future<Map<String, int>> getDashboardStats() async {
    try {
      final Database db = await _sqliteService.database;

      final sessionCount =
          Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM scan_sessions'),
          ) ??
          0;

      final deviceCount =
          Sqflite.firstIntValue(
            await db.rawQuery(
              'SELECT COUNT(DISTINCT deviceId) FROM scan_devices',
            ),
          ) ??
          0;

      final totalScans =
          Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM scan_devices'),
          ) ??
          0;

      final stats = {
        'sessions': sessionCount,
        'uniqueDevices': deviceCount,
        'totalScans': totalScans,
      };

      debugPrint('ScanRepository: Dashboard stats - $stats');
      return stats;
    } catch (e, stackTrace) {
      debugPrint('ScanRepository: Error getting dashboard stats: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Check if database has any data
  Future<bool> hasData() async {
    try {
      final Database db = await _sqliteService.database;
      final count =
          Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM scan_sessions'),
          ) ??
          0;

      final hasData = count > 0;
      debugPrint('ScanRepository: Has data: $hasData (count: $count)');
      return hasData;
    } catch (e, stackTrace) {
      debugPrint('ScanRepository: Error checking if has data: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // ============= Helper Methods =============

  double _calculateAverageRssi(List<BleDevice> devices) {
    if (devices.isEmpty) return 0.0;

    final int totalRssi = devices.fold(0, (sum, device) => sum + device.rssi!);
    return totalRssi / devices.length;
  }
}
