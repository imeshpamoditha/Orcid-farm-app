import 'package:flutter/foundation.dart';
import '../core/database_helper.dart';
import '../models/plant_model.dart';
import '../models/daily_record_model.dart';
import '../models/care_log_model.dart';

class PlantProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();

  List<PlantModel> _plants = [];
  bool _isLoading = false;
  String? _error;
  final Map<int, DailyRecordModel?> _latestRecords = {};

  List<PlantModel> get plants => _plants;
  bool get isLoading => _isLoading;
  String? get error => _error;
  Map<int, DailyRecordModel?> get latestRecords => _latestRecords;

  Future<void> loadPlants() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _plants = await _db.getPlants();
      for (final plant in _plants) {
        if (plant.id != null) {
          final records = await _db.getDailyRecords(plant.id!);
          _latestRecords[plant.id!] = records.isNotEmpty ? records.first : null;
        }
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addPlant(PlantModel plant) async {
    try {
      await _db.insertPlant(plant);
      await loadPlants();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> deletePlant(int id) async {
    try {
      await _db.deletePlant(id);
      await loadPlants();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<List<DailyRecordModel>> getDailyRecords(int plantId) async {
    return await _db.getDailyRecords(plantId);
  }

  Future<List<DailyRecordModel>> getRecentDailyRecords(
      int plantId, int days) async {
    return await _db.getRecentDailyRecords(plantId, days);
  }

  Future<void> addDailyRecord(DailyRecordModel record) async {
    await _db.insertDailyRecord(record);
    _latestRecords[record.plantId] = record;
    notifyListeners();
  }

  Future<List<CareLogModel>> getCareLogs(int plantId,
      {int limit = 7}) async {
    return await _db.getCareLogs(plantId, limit: limit);
  }

  Future<void> addCareLog(CareLogModel log) async {
    await _db.insertCareLog(log);
    notifyListeners();
  }
}
