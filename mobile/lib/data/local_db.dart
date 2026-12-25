import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'screening_model.dart';

class LocalScreeningDb {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    final dir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(dir.path, 'whtr_offline.db');
    _db = await openDatabase(
      dbPath,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE local_screenings (
            client_uuid TEXT PRIMARY KEY,
            subject_name TEXT NOT NULL,
            age INTEGER NOT NULL,
            gender TEXT NOT NULL,
            category TEXT NOT NULL,
            height_cm REAL,
            weight_kg REAL,
            bmi REAL,
            whtr REAL NOT NULL,
            waist_cm_est REAL,
            band TEXT NOT NULL,
            measurement_mode TEXT NOT NULL,
            parent_consent INTEGER NOT NULL,
            photo_in_report_consent INTEGER NOT NULL,
            created_at TEXT NOT NULL,
            synced INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE local_chat_history (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            sender TEXT NOT NULL,
            message TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS local_chat_history (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              sender TEXT NOT NULL,
              message TEXT NOT NULL,
              created_at TEXT NOT NULL
            )
          ''');
        }
      },
    );
    return _db!;
  }

  static Future<void> saveOffline(ScreeningRecord record) async {
    final db = await database;
    await db.insert(
      'local_screenings',
      record.toLocalMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<List<ScreeningRecord>> getAllLocal() async {
    final db = await database;
    final rows = await db.query('local_screenings', orderBy: 'created_at DESC');
    return rows.map(ScreeningRecord.fromMap).toList();
  }

  static Future<List<ScreeningRecord>> getUnsynced() async {
    final db = await database;
    final rows = await db.query(
      'local_screenings',
      where: 'synced = ?',
      whereArgs: [0],
      orderBy: 'created_at ASC',
    );
    return rows.map(ScreeningRecord.fromMap).toList();
  }

  static Future<void> markSynced(String clientUuid) async {
    final db = await database;
    await db.update(
      'local_screenings',
      {'synced': 1},
      where: 'client_uuid = ?',
      whereArgs: [clientUuid],
    );
  }

  static Future<void> clearAllLocal() async {
    final db = await database;
    await db.delete('local_screenings');
  }

  static Future<void> saveChatMessage(String sender, String message) async {
    final db = await database;
    await db.insert('local_chat_history', {
      'sender': sender,
      'message': message,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  static Future<List<Map<String, dynamic>>> getChatHistory() async {
    final db = await database;
    return db.query('local_chat_history', orderBy: 'id ASC');
  }

  static Future<void> clearChatHistory() async {
    final db = await database;
    await db.delete('local_chat_history');
  }

  /// Sweep any orphaned temporary photos or PDFs on app startup
  static Future<void> sweepTempFiles() async {
    try {
      final tmp = await getTemporaryDirectory();
      await for (final entity in tmp.list()) {
        if (entity is File) {
          final name = p.basename(entity.path);
          if (name.startsWith('whtr_front_') ||
              name.startsWith('whtr_side_') ||
              name.startsWith('whtr_report_')) {
            await entity.delete();
          }
        }
      }
    } catch (_) {
      // Ignore cleanup errors on startup
    }
  }
}
