import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/kinetic_models.dart';

class LocalDb {
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'kinetic_local.db');
    _db = await openDatabase(
      fullPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE app_rules (
            packageName TEXT PRIMARY KEY,
            mode TEXT NOT NULL,
            dailyOpenCap INTEGER NOT NULL,
            sessionMinutes INTEGER NOT NULL,
            cooldownMinutes INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE focus_logs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            dateKey TEXT NOT NULL,
            durationMinutes INTEGER NOT NULL,
            mode TEXT NOT NULL,
            createdAt INTEGER NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  Future<List<AppRule>> loadRules() async {
    final db = await database;
    final rows = await db.query('app_rules');
    return rows.map(AppRule.fromMap).toList();
  }

  Future<void> upsertRule(AppRule rule) async {
    final db = await database;
    await db.insert(
      'app_rules',
      rule.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> logFocusMinutes(int durationMinutes, String mode) async {
    final db = await database;
    final now = DateTime.now();
    final dateKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    await db.insert('focus_logs', {
      'dateKey': dateKey,
      'durationMinutes': durationMinutes,
      'mode': mode,
      'createdAt': now.millisecondsSinceEpoch,
    });
  }

  Future<int> getTodayFocusMinutes() async {
    final db = await database;
    final now = DateTime.now();
    final dateKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final res = await db.rawQuery(
      'SELECT COALESCE(SUM(durationMinutes), 0) as total FROM focus_logs WHERE dateKey = ?',
      [dateKey],
    );
    return (res.first['total'] as num?)?.toInt() ?? 0;
  }
}
