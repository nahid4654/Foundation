// Firebase values are supplied at build time with --dart-define.
// Never commit service-account keys or other server credentials to this app.
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static const String _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const String _senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const String _storageBucket = String.fromEnvironment('FIREBASE_STORAGE_BUCKET');
  static const String _authDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
  static const String _androidAppId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
  static const String _iosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const String _webAppId = String.fromEnvironment('FIREBASE_WEB_APP_ID');
  static const String _iosBundleId = String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID');
  static const String googleClientId = String.fromEnvironment('FIREBASE_GOOGLE_CLIENT_ID');
  static const String googleServerClientId = String.fromEnvironment('FIREBASE_GOOGLE_SERVER_CLIENT_ID');
  static const String recaptchaV3SiteKey = String.fromEnvironment('FIREBASE_RECAPTCHA_V3_SITE_KEY');
  static const bool appCheckEnabled = String.fromEnvironment('FIREBASE_APP_CHECK_ENABLED') == 'true';

  static bool get hasBaseConfiguration =>
      _apiKey.isNotEmpty && _projectId.isNotEmpty && _senderId.isNotEmpty;

  static FirebaseOptions get currentPlatform {
    if (!hasBaseConfiguration) {
      throw StateError('Firebase build configuration is missing.');
    }

    if (kIsWeb) {
      if (_webAppId.isEmpty) throw StateError('FIREBASE_WEB_APP_ID is missing.');
      return FirebaseOptions(
        apiKey: _apiKey,
        appId: _webAppId,
        messagingSenderId: _senderId,
        projectId: _projectId,
        authDomain: _authDomain.isEmpty ? null : _authDomain,
        storageBucket: _storageBucket.isEmpty ? null : _storageBucket,
      );
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        if (_androidAppId.isEmpty) throw StateError('FIREBASE_ANDROID_APP_ID is missing.');
        return FirebaseOptions(
          apiKey: _apiKey,
          appId: _androidAppId,
          messagingSenderId: _senderId,
          projectId: _projectId,
          storageBucket: _storageBucket.isEmpty ? null : _storageBucket,
        );
      case TargetPlatform.iOS:
        if (_iosAppId.isEmpty) throw StateError('FIREBASE_IOS_APP_ID is missing.');
        return FirebaseOptions(
          apiKey: _apiKey,
          appId: _iosAppId,
          messagingSenderId: _senderId,
          projectId: _projectId,
          storageBucket: _storageBucket.isEmpty ? null : _storageBucket,
          iosBundleId: _iosBundleId.isEmpty ? null : _iosBundleId,
        );
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        throw UnsupportedError('এই সংস্করণে Android, iOS ও Web সাপোর্ট করা হয়েছে।');
    }
  }
}
