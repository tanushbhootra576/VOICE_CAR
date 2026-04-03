class AppConstants {
  // MQTT Configuration
  static const String mqttBroker = 'broker.emqx.io';
  static const int mqttPort = 1883;
  static const String mqttClientId = 'smart_rescue_bot_app_'; // Suffix will be added in provider
  
  // MQTT Topics
  static const String topicSensors = 'smartbot/sensors';
  static const String topicControl = 'smartbot/control';
}
