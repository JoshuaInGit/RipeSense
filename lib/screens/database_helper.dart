import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static Database? _database;

  static Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  static Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'ripeness.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE results (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            fruit TEXT,
            level REAL,
            ripeness TEXT,
            timestamp TEXT
          )
        ''');
      },
    );
  }

  static Future<int> insertResult({
    required String fruit,
    required double level,
    required String ripeness,
  }) async {
    final db = await database;
    return await db.insert('results', {
      'fruit': fruit,
      'level': level,
      'ripeness': ripeness,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  static Future<List<Map<String, dynamic>>> getAllResults() async {
    final db = await database;
    return await db.query('results', orderBy: 'id DESC');
  }

  static Future<Map<String, dynamic>?> getLatestResult() async {
    final db = await database;
    final rows = await db.query('results', orderBy: 'id DESC', limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  static Future<void> deleteResult(int id) async {
    final db = await database;
    await db.delete('results', where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> deleteAll() async {
    final db = await database;
    await db.delete('results');
  }
}
