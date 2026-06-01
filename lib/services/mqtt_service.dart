import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import '../core/constants.dart';
import '../providers/sensor_provider.dart';

class MqttService {
  MqttServerClient? _client;
  final SensorProvider _sensorProvider;
  Timer? _reconnectTimer;
  bool _intentionalDisconnect = false;
  bool _isConnecting = false;

  MqttService(this._sensorProvider);

  Future<void> connect() async {
    // Prevent overlapping connection attempts
    if (_isConnecting) return;
    _isConnecting = true;
    _intentionalDisconnect = false;

    _cleanupClient();

    final clientId =
        'orchidcare_${DateTime.now().millisecondsSinceEpoch}';

    _client = MqttServerClient.withPort(
      AppConstants.brokerHost,
      clientId,
      AppConstants.brokerPort,
    );

    // ── SSL/TLS setup ──────────────────────────────────────────────
    // Do NOT assign SecurityContext.defaultContext — it conflicts with
    // Android's TLS stack and causes a silent handshake failure.
    // onBadCertificate bypass is sufficient for EMQX Cloud (Let's Encrypt).
    _client!.secure = true;
    _client!.onBadCertificate = (Object cert) => true;

    // ── Timeouts & keep-alive ──────────────────────────────────────
    _client!.keepAlivePeriod = 60;
    _client!.connectTimeoutPeriod = 10000; // 10 s — emulators can be slow
    _client!.autoReconnect = false;
    _client!.logging(on: false);

    // ── Callbacks ─────────────────────────────────────────────────
    _client!.onConnected = _onConnected;
    _client!.onDisconnected = _onDisconnected;

    // ── CONNECT packet ─────────────────────────────────────────────
    // withWillQos removed — some brokers reject it without a will topic set
    _client!.connectionMessage = MqttConnectMessage()
        .withClientIdentifier(clientId)
        .authenticateAs(
            AppConstants.mqttUsername, AppConstants.mqttPassword)
        .startClean();

    try {
      final status = await _client!.connect();
      if (status?.state != MqttConnectionState.connected) {
        debugPrint('[MQTT] Unexpected state: ${status?.state}');
        _sensorProvider.setConnected(false);
        _scheduleReconnect();
      }
    } catch (e) {
      debugPrint('[MQTT] Connect error: $e');
      _sensorProvider.setConnected(false);
      _scheduleReconnect();
    } finally {
      _isConnecting = false;
    }
  }

  void _onConnected() {
    debugPrint('[MQTT] ✅ Connected to broker');
    _sensorProvider.setConnected(true);
    _subscribeToTopics();
  }

  void _onDisconnected() {
    debugPrint('[MQTT] ❌ Disconnected');
    _sensorProvider.setConnected(false);
    if (!_intentionalDisconnect) {
      _scheduleReconnect();
    }
  }

  void _subscribeToTopics() {
    if (_client == null) return;

    for (final topic in AppConstants.allTopics) {
      _client!.subscribe(topic, MqttQos.atLeastOnce);
      debugPrint('[MQTT] Subscribed → $topic');
    }

    _client!.updates
        ?.listen((List<MqttReceivedMessage<MqttMessage?>>? messages) {
      if (messages == null) return;
      for (final msg in messages) {
        final published = msg.payload as MqttPublishMessage;
        final payload = MqttPublishPayload.bytesToStringAsString(
            published.payload.message);
        _handleMessage(msg.topic, payload);
      }
    });
  }

  void _handleMessage(String topic, String payload) {
    try {
      final data = jsonDecode(payload) as Map<String, dynamic>;
      final value = (data['value'] as num).toDouble();
      debugPrint('[MQTT] $topic → $value');

      switch (topic) {
        case AppConstants.topicTemperature:
          _sensorProvider.updateTemperature(value);
        case AppConstants.topicHumidity:
          _sensorProvider.updateHumidity(value);
        case AppConstants.topicLight:
          _sensorProvider.updateLight(value);
        case AppConstants.topicPlant1Soil:
          _sensorProvider.updatePlant1Soil(value);
        case AppConstants.topicPlant2Soil:
          _sensorProvider.updatePlant2Soil(value);
      }
    } catch (e) {
      debugPrint('[MQTT] Parse error [$topic]: $e  payload="$payload"');
    }
  }

  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 8), () {
      if (!_intentionalDisconnect && !_isConnecting) {
        debugPrint('[MQTT] Attempting reconnect...');
        connect();
      }
    });
  }

  void _cleanupClient() {
    try {
      _client?.disconnect();
    } catch (_) {}
    _client = null;
  }

  void disconnect() {
    _intentionalDisconnect = true;
    _reconnectTimer?.cancel();
    _cleanupClient();
    _sensorProvider.setConnected(false);
  }

  bool get isConnected =>
      _client?.connectionStatus?.state == MqttConnectionState.connected;
}
