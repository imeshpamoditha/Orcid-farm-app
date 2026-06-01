class AppConstants {
  // Gemini API
  static const String geminiApiKey = 'YOUR_GEMINI_API_KEY_HERE';

  // MQTT Broker Configuration
  static const String brokerHost =
      'hc701d87.ala.asia-southeast1.emqxsl.com';
  static const int brokerPort = 8883;
  static const String mqttUsername = 'Custom_Projects';
  static const String mqttPassword = '2T4M62575BzvBvw';

  // MQTT Topics
  static const String topicTemperature = 'orchid/farm/temperature';
  static const String topicHumidity = 'orchid/farm/humidity';
  static const String topicLight = 'orchid/farm/light';
  static const String topicPlant1Soil = 'orchid/plant1/soil';
  static const String topicPlant2Soil = 'orchid/plant2/soil';

  static const List<String> allTopics = [
    topicTemperature,
    topicHumidity,
    topicLight,
    topicPlant1Soil,
    topicPlant2Soil,
  ];

  // AI Classes
  static const List<String> diseaseClasses = [
    'Orchid - Leaf Scab',
    'Orchid - Black Rot',
    'Orchid - Rust Disease',
    'Orchid - Healthy',
    'Orchid - Healthy',
    'Orchid - Powdery Mildew',
    'Orchid - Healthy',
    'Orchid - Gray Leaf Spot',
    'Orchid - Rust Spots',
    'Orchid - Leaf Blight',
    'Orchid - Healthy',
    'Orchid - Black Rot',
    'Orchid - Black Spot Disease',
    'Orchid - Leaf Blight',
    'Orchid - Healthy',
    'Orchid - Yellowing Disease',
    'Orchid - Bacterial Brown Spot',
    'Orchid - Healthy',
    'Orchid - Bacterial Brown Spot',
    'Orchid - Healthy',
    'Orchid - Anthracnose',
    'Orchid - Root and Leaf Rot',
    'Orchid - Healthy',
    'Orchid - Healthy',
    'Orchid - Healthy',
    'Orchid - Powdery Mildew',
    'Orchid - Leaf Scorch / Sunburn',
    'Orchid - Healthy',
    'Orchid - Bacterial Brown Spot',
    'Orchid - Anthracnose',
    'Orchid - Root and Leaf Rot',
    'Orchid - Leaf Mold / Fungal Infection',
    'Orchid - Septoria Leaf Spot',
    'Orchid - Spider Mite Infestation',
    'Orchid - Ring Spot Disease',
    'Orchid - Viral Yellowing',
    'Orchid - Mosaic Virus',
    'Orchid - Healthy',
    'Not a leaf - please retake photo',
  ];

  // Soil Sensor Options
  static const Map<String, String> soilSensorOptions = {
    'Soil Sensor 1 (Plant 1)': topicPlant1Soil,
    'Soil Sensor 2 (Plant 2)': topicPlant2Soil,
  };

  // Default Plants for First Launch
  static const String defaultPlant1Name = 'Orchid Plant 1';
  static const String defaultPlant2Name = 'Orchid Plant 2';

  // Database
  static const String dbName = 'orchidcare.db';
  static const int dbVersion = 1;
}
