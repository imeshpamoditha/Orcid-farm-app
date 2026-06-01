import '../models/daily_record_model.dart';

class DigitalTwinResult {
  final int stressScore;
  final String prediction;
  final String recommendation;

  const DigitalTwinResult({
    required this.stressScore,
    required this.prediction,
    required this.recommendation,
  });
}

class DigitalTwinService {
  DigitalTwinResult calculate({
    required double soilMoisture,
    required double temperature,
    required double humidity,
    required List<DailyRecordModel> recentRecords,
  }) {
    int stress = 0;

    // ── Soil Moisture ──────────────────────────────────
    if (soilMoisture < 30) {
      stress += 35;
    } else if (soilMoisture < 50) {
      stress += 15;
    }

    // ── Temperature ────────────────────────────────────
    if (temperature > 32 || temperature < 15) {
      stress += 20;
    } else if (temperature >= 25) {
      stress += 5;
    }

    // ── Humidity ───────────────────────────────────────
    if (humidity > 80) {
      stress += 15;
    } else if (humidity < 40) {
      stress += 10;
    }

    // ── Disease History (last 7 days) ──────────────────
    final diseaseCount = recentRecords
        .where((r) => r.diseaseResult != 'Healthy')
        .length;
    if (diseaseCount == 1) {
      stress += 10;
    } else if (diseaseCount == 2) {
      stress += 20;
    } else if (diseaseCount >= 3) {
      stress += 30;
    }

    // ── Moisture Drop Rate (last 3 days) ───────────────
    final last3 = recentRecords.take(3).toList();
    if (last3.length >= 2) {
      // Use health score as proxy for moisture trend
      final oldest = last3.last.healthScore;
      final newest = last3.first.healthScore;
      if (oldest - newest > 20) {
        stress += 15;
      }
    }

    // Clamp to 0-100
    stress = stress.clamp(0, 100);

    // ── Prediction Text ────────────────────────────────
    String prediction;
    if (stress <= 30) {
      prediction = 'Plant condition stable 🌿';
    } else if (stress <= 60) {
      prediction = 'Monitor closely — mild stress detected ⚠️';
    } else {
      prediction = 'High risk detected — immediate attention needed 🚨';
    }

    // ── Recommendation ─────────────────────────────────
    String recommendation;
    if (soilMoisture < 30) {
      recommendation = 'Water the plant immediately';
    } else if (diseaseCount > 2) {
      recommendation =
          'Apply fungicide — disease trend detected';
    } else if (humidity > 80 && temperature > 28) {
      recommendation =
          'Improve ventilation — fungal risk conditions';
    } else if (stress > 60) {
      recommendation = 'Inspect plant physically for issues';
    } else {
      recommendation = 'No action needed — plant is doing well';
    }

    return DigitalTwinResult(
      stressScore: stress,
      prediction: prediction,
      recommendation: recommendation,
    );
  }
}
