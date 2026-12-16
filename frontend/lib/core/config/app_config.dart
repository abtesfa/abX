
class AppConfig {
  static String get apiBaseUrl {
    const override = String.fromEnvironment('API_BASE_URL');

    final configuredBase = override.isNotEmpty
        ? override
        : 'https://abx-production-e13c079b.up.railway.app';

    // All backend controllers use the /api prefix.
    // Avoid adding it twice if the override already contains it.
    final normalizedBase = configuredBase.replaceFirst(
      RegExp(r'/+$'),
      '',
    );

    if (normalizedBase.endsWith('/api')) {
      return normalizedBase;
    }

    return '$normalizedBase/api';
  }
}
