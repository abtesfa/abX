
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';
import 'app_config.dart';

class RemoteConfigService {
  RemoteConfigService._();

  static const String _apiBaseUrlKey = 'API_BASE_URL';

  static const String _fallbackBaseUrl =
      'https://abx-production-e13c079b.up.railway.app';

  static Future<void> initialize() async {
    // Firebase Remote Config is currently configured for Android and iOS.
    if (!Platform.isAndroid && !Platform.isIOS) {
      debugPrint('ABX: Firebase Remote Config skipped on this platform.');
      return;
    }

    try {
      // Avoid initializing Firebase more than once.
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }

      final remoteConfig = FirebaseRemoteConfig.instance;

      await remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 5),
          minimumFetchInterval: const Duration(hours: 12),
        ),
      );

      await remoteConfig.setDefaults({
        _apiBaseUrlKey: _fallbackBaseUrl,
      });

      try {
        await remoteConfig
            .fetchAndActivate()
            .timeout(const Duration(seconds: 6));
      } catch (error) {
        debugPrint('ABX: Remote Config fetch failed: $error');
      }

      final configuredUrl =
          remoteConfig.getString(_apiBaseUrlKey).trim();

      if (configuredUrl.isNotEmpty) {
        AppConfig.updateRemoteBaseUrl(configuredUrl);
      }

      debugPrint(
        'ABX: API base URL configured: ${AppConfig.apiBaseUrl}',
      );
    } catch (error, stackTrace) {
      debugPrint('ABX: Firebase initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }
}
