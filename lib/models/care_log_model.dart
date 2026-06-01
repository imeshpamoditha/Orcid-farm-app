class CareLogModel {
  final int? id;
  final int plantId;
  final String date;
  final String action;
  final String? note;

  CareLogModel({
    this.id,
    required this.plantId,
    required this.date,
    required this.action,
    this.note,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'plant_id': plantId,
      'date': date,
      'action': action,
      'note': note,
    };
  }

  factory CareLogModel.fromMap(Map<String, dynamic> map) {
    return CareLogModel(
      id: map['id'] as int?,
      plantId: map['plant_id'] as int,
      date: map['date'] as String,
      action: map['action'] as String,
      note: map['note'] as String?,
    );
  }
}
