import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class SqliteService {
  static const String _databaseName = 'ble_scanner.db';
  static const int _databaseVersion = 1;

  // Singleton pattern
  SqliteService._privateConstructor();
  static final SqliteService instance = SqliteService._privateConstructor();

  static Database? _database;

  // Get database instance
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  // Initialize database
  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), _databaseName);
    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  // Create tables
  Future<void> _onCreate(Database db, int version) async {
    // Create scan_sessions table
    await db.execute('''
      CREATE TABLE scan_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        timestamp TEXT NOT NULL,
        deviceCount INTEGER NOT NULL,
        averageRssi REAL NOT NULL
      )
    ''');

    // Create scan_devices table
    await db.execute('''
      CREATE TABLE scan_devices (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        timestamp TEXT NOT NULL,
        deviceId TEXT NOT NULL,
        name TEXT,
        rssi INTEGER NOT NULL
      )
    ''');
  }

  // Handle database upgrades
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Handle future schema changes here
  }

  // Close database
  Future<void> close() async {
    final db = await database;
    db.close();
    _database = null;
  }

  // Clear all data (useful for testing)
  Future<void> clearDatabase() async {
    final db = await database;
    await db.delete('scan_sessions');
    await db.delete('scan_devices');
  }
}
