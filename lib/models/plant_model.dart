class PlantModel {
  final int? id;
  final String name;
  final String dateAdded;
  final String soilTopic;

  PlantModel({
    this.id,
    required this.name,
    required this.dateAdded,
    required this.soilTopic,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'date_added': dateAdded,
      'soil_topic': soilTopic,
    };
  }

  factory PlantModel.fromMap(Map<String, dynamic> map) {
    return PlantModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      dateAdded: map['date_added'] as String,
      soilTopic: map['soil_topic'] as String,
    );
  }

  PlantModel copyWith({
    int? id,
    String? name,
    String? dateAdded,
    String? soilTopic,
  }) {
    return PlantModel(
      id: id ?? this.id,
      name: name ?? this.name,
      dateAdded: dateAdded ?? this.dateAdded,
      soilTopic: soilTopic ?? this.soilTopic,
    );
  }
}
