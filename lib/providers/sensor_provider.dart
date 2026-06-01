import 'package:flutter/foundation.dart';

class SensorProvider extends ChangeNotifier {
  double _temperature = 0.0;
  double _humidity = 0.0;
  double _light = 0.0;
  double _plant1Soil = 0.0;
  double _plant2Soil = 0.0;
  bool _isConnected = false;

  double get temperature => _temperature;
  double get humidity => _humidity;
  double get light => _light;
  double get plant1Soil => _plant1Soil;
  double get plant2Soil => _plant2Soil;
  bool get isConnected => _isConnected;

  void updateTemperature(double value) {
    _temperature = value;
    notifyListeners();
  }

  void updateHumidity(double value) {
    _humidity = value;
    notifyListeners();
  }

  void updateLight(double value) {
    _light = value;
    notifyListeners();
  }

  void updatePlant1Soil(double value) {
    _plant1Soil = value;
    notifyListeners();
  }

  void updatePlant2Soil(double value) {
    _plant2Soil = value;
    notifyListeners();
  }

  void setConnected(bool connected) {
    _isConnected = connected;
    notifyListeners();
  }

  double getSoilForTopic(String topic) {
    if (topic == 'orchid/plant1/soil') return _plant1Soil;
    if (topic == 'orchid/plant2/soil') return _plant2Soil;
    return 0.0;
  }
}
