class AppConfig {
  static const String appName = 'TapBerkah';
  static const bool isDemoMode = true;

  // Endpoint REST API PHP + MySQL (tapber_fmatourc) di Jagoan Hosting
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://tapber.fmatour.com/api',
  );

  static bool get isApiConfigured => apiBaseUrl.trim().isNotEmpty;

  static const String demoPhone = '081234567890';
  static const String demoPassword = 'Demo123!';
}
