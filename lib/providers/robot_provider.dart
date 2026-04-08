import 'dart:convert';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_browser_client.dart'; // REQUIRED FOR WEB
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../utils/constants.dart';

enum RobotStatus { disconnected, connecting, connected, reconnecting }
enum SafetyStatus { safe, warning, danger }
enum PhysicalState { idle, moving, danger } 

class AlertLog {
  final String message;
  final DateTime time;
  final SafetyStatus level;
  AlertLog(this.message, this.level) : time = DateTime.now();
}

class RobotProvider extends ChangeNotifier {
  MqttBrowserClient? _client;
  RobotStatus _connectionStatus = RobotStatus.disconnected;
  
  // Sensor Data
  double _distance = 0.0;
  double _gasLevel = 0.0;
  bool _fireDetected = false;
  double _temperature = 0.0;
  double _humidity = 0.0;

  // History for charts
  final List<double> _distanceHistory = [];
  final List<double> _gasHistory = [];
  final List<double> _tempHistory = [];

  late FlutterTts _tts;
  SafetyStatus _lastSpokenStatus = SafetyStatus.safe;

  bool _isAutoMode = false;
  String _lastCommand = 'stop';
  
  bool _isFlashlightOn = false;
  
  final List<AlertLog> _alertHistory = [];

  // GPS & Emergency Logic
  Position? _currentLocation = Position(
    latitude: 12.8406,
    longitude: 80.1534,
    timestamp: DateTime.now(),
    accuracy: 100.0,
    altitude: 0.0,
    altitudeAccuracy: 0.0,
    heading: 0.0,
    headingAccuracy: 0.0,
    speed: 0.0,
    speedAccuracy: 0.0
  );
  String emergencyNumber = "911"; // Default emergency number
  DateTime? _lastEmergencyCallTime;

  RobotProvider() {
    _initLocationTracking();
    _initTts();
  }

  void _initTts() {
    _tts = FlutterTts();
    _tts.setLanguage("en-US");
    _tts.setPitch(1.0);
    _tts.setSpeechRate(0.5);
  }

  Future<void> _initLocationTracking() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      
      if (permission == LocationPermission.deniedForever) return;

      // Get initial position
      Position pos = await Geolocator.getCurrentPosition()
          .timeout(const Duration(seconds: 5));
      _currentLocation = pos;
      notifyListeners();

      // Listen to location updates
      Geolocator.getPositionStream(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.best)
      ).listen((Position position) {
        _currentLocation = position;
        notifyListeners();
      });
    } catch (e) {
      log("Geolocator Error: $e");
      // Fallback location already set
      notifyListeners();
    }
  }

  // Getters
  RobotStatus get connectionStatus => _connectionStatus;
  double get distance => _distance;
  double get gasLevel => _gasLevel;
  bool get fireDetected => _fireDetected;
  double get temperature => _temperature;
  double get humidity => _humidity;
  bool get isAutoMode => _isAutoMode;
  List<AlertLog> get alertHistory => _alertHistory;
  Position? get currentLocation => _currentLocation;
  List<double> get distanceHistory => _distanceHistory;
  List<double> get gasHistory => _gasHistory;
  List<double> get tempHistory => _tempHistory;
  bool get isFlashlightOn => _isFlashlightOn;

  PhysicalState get physicalState {
    if (currentSafetyStatus == SafetyStatus.danger) return PhysicalState.danger;
    if (_lastCommand != 'stop' && _lastCommand != 'AUTO_MODE_ON' && _lastCommand != 'AUTO_MODE_OFF') return PhysicalState.moving;
    return PhysicalState.idle;
  }

  SafetyStatus get currentSafetyStatus {
    if (_fireDetected || _gasLevel > 70 || _distance < 10) {
      return SafetyStatus.danger;
    } else if (_gasLevel > 40 || _distance < 30 || _temperature > 40) {
      return SafetyStatus.warning;
    }
    return SafetyStatus.safe;
  }

  void toggleAutoMode(bool value) {
    _isAutoMode = value;
    sendCommand(_isAutoMode ? 'AUTO_MODE_ON' : 'AUTO_MODE_OFF');
    notifyListeners();
  }

  void toggleFlashlight() {
    _isFlashlightOn = !_isFlashlightOn;
    sendCommand(_isFlashlightOn ? 'LIGHT_ON' : 'LIGHT_OFF');
    notifyListeners();
  }

  Future<void> connect() async {
    _connectionStatus = RobotStatus.connecting;
    notifyListeners();

    final String clientId = "${AppConstants.mqttClientId}${DateTime.now().millisecondsSinceEpoch}";

    // EMQX SECURE WEBSOCKETS (PORT 8084)
    _client = MqttBrowserClient('wss://${AppConstants.mqttBroker}/mqtt', clientId);
    _client!.port = 8084;
    _client!.logging(on: false);
    _client!.keepAlivePeriod = 20;
    _client!.onDisconnected = onDisconnected;
    _client!.onConnected = onConnected;
    _client!.onSubscribed = onSubscribed;
    _client!.pongCallback = pong;

    final connMess = MqttConnectMessage()
        .withClientIdentifier(clientId)
        .withWillTopic('smartbot/status')
        .withWillMessage('offline')
        .startClean()
        .withWillQos(MqttQos.atLeastOnce);
    
    _client!.connectionMessage = connMess;

    try {
      log('MQTT: Connecting to emqx wss broker...');
      await _client!.connect();
    } catch (e) {
      log('MQTT Exception: $e');
      disconnect();
      return;
    }

    if (_client!.connectionStatus!.state == MqttConnectionState.connected) {
      log('MQTT: Connected');
      _connectionStatus = RobotStatus.connected;
      
      _client!.subscribe(AppConstants.topicSensors, MqttQos.atMostOnce);

      _client!.updates!.listen((List<MqttReceivedMessage<MqttMessage?>>? c) {
        final recMess = c![0].payload as MqttPublishMessage;
        final payload = MqttPublishPayload.bytesToStringAsString(recMess.payload.message);
        
        log('MQTT: Received message: $payload from topic: ${c[0].topic}>');
        _parseSensorData(payload);
        _handleVoiceAlerts();
      });

    } else {
      log('MQTT: Connection failed - disconnecting, status is ${_client!.connectionStatus}');
      disconnect();
    }
    notifyListeners();
  }

  void _parseSensorData(String payload) {
    try {
      final data = json.decode(payload);
      if (data.containsKey('distance')) _distance = (data['distance'] as num).toDouble();
      if (data.containsKey('gas')) _gasLevel = (data['gas'] as num).toDouble();
      if (data.containsKey('fire')) _fireDetected = data['fire'] == 1 || data['fire'] == true;
      if (data.containsKey('temp')) _temperature = (data['temp'] as num).toDouble();
      if (data.containsKey('hum')) _humidity = (data['hum'] as num).toDouble();
      
      // Update Location from ESP32 internet IP
      if (data.containsKey('lat') && data.containsKey('lng')) {
        double newLat = (data['lat'] as num).toDouble();
        double newLng = (data['lng'] as num).toDouble();
        // Fallback to ESP32 location if it returns a valid coordinate
        if (newLat != 0.0 && newLng != 0.0) {
           _currentLocation = Position(
             latitude: newLat,
             longitude: newLng,
             timestamp: DateTime.now(),
             accuracy: 100.0,
             altitude: 0.0,
             altitudeAccuracy: 0.0,
             heading: 0.0,
             headingAccuracy: 0.0,
             speed: 0.0,
             speedAccuracy: 0.0
           );
        }
      }
      _updateHistory(_distanceHistory, _distance);
      _updateHistory(_gasHistory, _gasLevel);
      _updateHistory(_tempHistory, _temperature);

      _checkAndLogAlerts();

      // Auto Safety feature override (example)
      if (_isAutoMode && currentSafetyStatus == SafetyStatus.danger) {
         // Optionally send an automatic stop command if danger is detected while in auto mode
         sendCommand('stop');
      }

      notifyListeners();
    } catch (e) {
      log('MQTT Error parsing JSON: $e');
    }
  }

  void _updateHistory(List<double> history, double newValue) {
    history.add(newValue);
    if (history.length > 20) history.removeAt(0);
  }

  void _handleVoiceAlerts() {
    final status = currentSafetyStatus;
    if (status != _lastSpokenStatus) {
      if (status == SafetyStatus.danger) {
        String alert = "Emergency! ";
        if (_fireDetected) alert += "Fire detected! ";
        if (_gasLevel > 70) alert += "Critical gas leak! ";
        if (_distance < 15) alert += "Immediate obstacle detected! ";
        _speak(alert);
      } else if (status == SafetyStatus.warning) {
        _speak("Warning. Sensors reaching hazardous levels.");
      }
      _lastSpokenStatus = status;
    }
  }

  Future<void> _speak(String text) async {
    await _tts.speak(text);
  }

  void _checkAndLogAlerts() {
    bool emergencyTriggered = false;

    if (_fireDetected) {
       _addAlert("Fire Detected! Triggering Emergency Dispatch.", SafetyStatus.danger);
       emergencyTriggered = true;
    } else if (_gasLevel > 70) {
       _addAlert("Critical Gas Leak Detected!", SafetyStatus.danger);
    } else if (_gasLevel > 40) {
       _addAlert("High Gas Warning", SafetyStatus.warning);
    }
    if (_distance < 10) {
       _addAlert("Collision Warning (Close proximity)", SafetyStatus.danger);
    }

    if (emergencyTriggered) {
      _triggerEmergencyCall();
    }
  }

  Future<void> _triggerEmergencyCall() async {
    // 5 Minute cooldown to prevent calling/texting 100 times in a row
    if (_lastEmergencyCallTime != null && DateTime.now().difference(_lastEmergencyCallTime!).inMinutes < 5) {
      return; 
    }
    _lastEmergencyCallTime = DateTime.now();
    log("EMERGENCY PROTOCOL TRIGGERED: Messaging $emergencyNumber");

    String mapsLink = "Unknown Location";
    if (_currentLocation != null) {
      mapsLink = "https://www.google.com/maps/search/?api=1&query=${_currentLocation!.latitude},${_currentLocation!.longitude}";
    }

    String message = "EMERGENCY! Smart Rescue Bot detected a Critical Fire/Gas Leak at this location: $mapsLink . Please dispatch help immediately!";

    // Format for SMS
    final Uri smsUri = Uri(
      scheme: 'sms',
      path: emergencyNumber,
      queryParameters: <String, String>{
        'body': message,
      },
    );

    if (await canLaunchUrl(smsUri)) {
      await launchUrl(smsUri);
    } else {
      log("Could not launch SMS messenger.");
    }
  }

  Future<void> callEmergency() async {
    final Uri telUri = Uri(scheme: 'tel', path: emergencyNumber);
    if (await canLaunchUrl(telUri)) {
      await launchUrl(telUri);
    } else {
      log("Could not launch phone dialer.");
    }
  }

  Future<void> findNearbyFirefighters() async {
    if (_currentLocation == null) return;
    final String query = "fire station";
    final double lat = _currentLocation!.latitude;
    final double lng = _currentLocation!.longitude;
    final Uri googleMapsSearchUrl = Uri.parse("https://www.google.com/maps/search/$query/@$lat,$lng,14z");
    
    try {
      await launchUrl(googleMapsSearchUrl);
    } catch (e) {
      log("Could not launch Google Maps search: $e");
    }
  }

  Future<void> openInGoogleMaps() async {
    if (_currentLocation == null) return;
    final double lat = _currentLocation!.latitude;
    final double lng = _currentLocation!.longitude;
    final Uri url = Uri.parse("https://www.google.com/maps/search/?api=1&query=$lat,$lng");
    
    try {
      await launchUrl(url);
    } catch (e) {
      log("Could not open Google Maps: $e");
    }
  }

  void _addAlert(String msg, SafetyStatus level) {
      if (_alertHistory.isNotEmpty && _alertHistory.first.message == msg && DateTime.now().difference(_alertHistory.first.time).inSeconds < 10) {
         return; // Avoid spamming same alert
      }
      _alertHistory.insert(0, AlertLog(msg, level));
      if (_alertHistory.length > 20) _alertHistory.removeLast();
  }

  void sendCommand(String cmd) {
    _lastCommand = cmd;
    if (_connectionStatus != RobotStatus.connected || _client == null) return;
    
    final builder = MqttClientPayloadBuilder();
    builder.addString(cmd);
    
    _client!.publishMessage(AppConstants.topicControl, MqttQos.exactlyOnce, builder.payload!);
    log('MQTT: Sent command: $cmd');
  }

  void emergencyStop() {
    sendCommand('stop');
    if (_isAutoMode) {
      _isAutoMode = false;
      notifyListeners();
    }
  }

  void disconnect() {
    log('MQTT: Disconnecting');
    if (_client != null) {
      _client!.disconnect();
    }
    _connectionStatus = RobotStatus.disconnected;
    notifyListeners();
  }

  void onConnected() {
    log('MQTT: Connected callback');
  }

  void onDisconnected() {
    log('MQTT: Disconnected callback');
    if (_client!.connectionStatus!.disconnectionOrigin == MqttDisconnectionOrigin.solicited) {
      log('MQTT: Solicited disconnection');
    } else {
      log('MQTT: Unsolicited disconnection');
      _connectionStatus = RobotStatus.reconnecting;
      notifyListeners();
      // Simple reconnect logic
      Future.delayed(Duration(seconds: 5), () {
         if (_connectionStatus != RobotStatus.connected) {
            connect();
         }
      });
    }
  }

  void onSubscribed(String topic) {
    log('MQTT: Subscribed to $topic');
  }

  void pong() {
    log('MQTT: Ping response client callback invoked');
  }
}
