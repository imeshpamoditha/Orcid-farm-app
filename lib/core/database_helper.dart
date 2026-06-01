import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import '../models/plant_model.dart';
import '../models/daily_record_model.dart';
import '../models/care_log_model.dart';
import 'constants.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dir = await getApplicationDocumentsDirectory();
    final path = join(dir.path, AppConstants.dbName);
    return await openDatabase(
      path,
      version: AppConstants.dbVersion,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE plants (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        date_added TEXT NOT NULL,
        soil_topic TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE daily_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        plant_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        health_score REAL NOT NULL,
        disease_result TEXT NOT NULL,
        confidence REAL NOT NULL,
        image_path TEXT,
        FOREIGN KEY (plant_id) REFERENCES plants(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE care_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        plant_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        action TEXT NOT NULL,
        note TEXT,
        FOREIGN KEY (plant_id) REFERENCES plants(id)
      )
    ''');

    // Pre-insert 2 default plants
    final now = DateTime.now().toIso8601String().split('T').first;
    await db.insert('plants', {
      'name': AppConstants.defaultPlant1Name,
      'date_added': now,
      'soil_topic': AppConstants.topicPlant1Soil,
    });
    await db.insert('plants', {
      'name': AppConstants.defaultPlant2Name,
      'date_added': now,
      'soil_topic': AppConstants.topicPlant2Soil,
    });
  }

  // ── Plants ─────────────────────────────────────────────────────
  Future<List<PlantModel>> getPlants() async {
    final db = await database;
    final maps = await db.query('plants', orderBy: 'id ASC');
    return maps.map(PlantModel.fromMap).toList();
  }

  Future<int> insertPlant(PlantModel plant) async {
    final db = await database;
    return await db.insert('plants', plant.toMap());
  }

  Future<void> deletePlant(int id) async {
    final db = await database;
    await db.delete('plants', where: 'id = ?', whereArgs: [id]);
  }

  // ── Daily Records ───────────────────────────────────────────────
  Future<List<DailyRecordModel>> getDailyRecords(int plantId) async {
    final db = await database;
    final maps = await db.query(
      'daily_records',
      where: 'plant_id = ?',
      whereArgs: [plantId],
      orderBy: 'date DESC, id DESC',
    );
    return maps.map(DailyRecordModel.fromMap).toList();
  }

  Future<List<DailyRecordModel>> getRecentDailyRecords(
      int plantId, int days) async {
    final db = await database;
    final cutoff = DateTime.now()
        .subtract(Duration(days: days))
        .toIso8601String()
        .split('T')
        .first;
    final maps = await db.query(
      'daily_records',
      where: 'plant_id = ? AND date >= ?',
      whereArgs: [plantId, cutoff],
      orderBy: 'date ASC',
    );
    return maps.map(DailyRecordModel.fromMap).toList();
  }

  Future<int> insertDailyRecord(DailyRecordModel record) async {
    final db = await database;
    return await db.insert('daily_records', record.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ── Care Logs ───────────────────────────────────────────────────
  Future<List<CareLogModel>> getCareLogs(int plantId,
      {int limit = 7}) async {
    final db = await database;
    final maps = await db.query(
      'care_logs',
      where: 'plant_id = ?',
      whereArgs: [plantId],
      orderBy: 'date DESC',
      limit: limit,
    );
    return maps.map(CareLogModel.fromMap).toList();
  }

  Future<int> insertCareLog(CareLogModel log) async {
    final db = await database;
    return await db.insert('care_logs', log.toMap());
  }
}
