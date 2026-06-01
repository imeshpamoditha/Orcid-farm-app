class DailyRecordModel {
  final int? id;
  final int plantId;
  final String date;
  final double healthScore;
  final String diseaseResult;
  final double confidence;
  final String? imagePath;

  DailyRecordModel({
    this.id,
    required this.plantId,
    required this.date,
    required this.healthScore,
    required this.diseaseResult,
    required this.confidence,
    this.imagePath,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'plant_id': plantId,
      'date': date,
      'health_score': healthScore,
      'disease_result': diseaseResult,
      'confidence': confidence,
      'image_path': imagePath,
    };
  }

  factory DailyRecordModel.fromMap(Map<String, dynamic> map) {
    return DailyRecordModel(
      id: map['id'] as int?,
      plantId: map['plant_id'] as int,
      date: map['date'] as String,
      healthScore: (map['health_score'] as num).toDouble(),
      diseaseResult: map['disease_result'] as String,
      confidence: (map['confidence'] as num).toDouble(),
      imagePath: map['image_path'] as String?,
    );
  }
}
