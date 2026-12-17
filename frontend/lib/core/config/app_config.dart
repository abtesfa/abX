
class AppConfig {
  static const String _fallbackBaseUrl =
      'https://abx-production-e13c079b.up.railway.app';

  static String? _remoteBaseUrl;

  /// Called by Remote Config after Firebase provides a valid URL.
  static void updateRemoteBaseUrl(String value) {
    final validatedUrl = _validateBaseUrl(value);

    if (validatedUrl != null) {
      _remoteBaseUrl = validatedUrl;
    }
  }

  static String get apiBaseUrl {
    const override = String.fromEnvironment('API_BASE_URL');

    final configuredBase = override.isNotEmpty
        ? override
        : (_remoteBaseUrl ?? _fallbackBaseUrl);

    final normalizedBase = configuredBase.replaceFirst(
      RegExp(r'/+$'),
      '',
    );

    if (normalizedBase.endsWith('/api')) {
      return normalizedBase;
    }

    return '$normalizedBase/api';
  }

  static String? _validateBaseUrl(String value) {
    final trimmed = value.trim();
    final uri = Uri.tryParse(trimmed);

    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.hasQuery ||
        uri.hasFragment) {
      return null;
    }

    return trimmed.replaceFirst(RegExp(r'/+$'), '');
  }
}
