
class AppConfig {
  static String get apiBaseUrl {
    const override = String.fromEnvironment('API_BASE_URL');

    if (override.isNotEmpty) {
      return override;
    }

    return 'https://abx-production-e13c079b.up.railway.app';
  }
}
