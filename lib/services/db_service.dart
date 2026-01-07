import 'dart:async';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
// dart:io not required directly here

import '../providers/report_provider.dart';

class DBService {
  static final DBService _instance = DBService._internal();
  factory DBService() => _instance;
  DBService._internal();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dbPath = join(docsDir.path, 'c_alert.db');
    return await openDatabase(
      dbPath,
      version: 1,
      onCreate: _onCreate,
    );
  }

  FutureOr<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE reports (
        id TEXT PRIMARY KEY,
        description TEXT,
        imagePath TEXT,
        timestamp INTEGER,
        latitude REAL,
        longitude REAL,
        authenticityScore REAL,
        isAnonymous INTEGER,
        status TEXT
      )
    ''');
  }

  Future<void> insertReport(Report report) async {
    final db = await database;
    await db.insert('reports', report.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Report>> getReports() async {
    final db = await database;
    final rows = await db.query('reports', orderBy: 'timestamp DESC');
    return rows.map((r) => Report.fromMap(r)).toList();
  }

  Future<void> updateReportStatus(String id, String status) async {
    final db = await database;
    await db.update('reports', {'status': status}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteReport(String id) async {
    final db = await database;
    await db.delete('reports', where: 'id = ?', whereArgs: [id]);
  }
}
