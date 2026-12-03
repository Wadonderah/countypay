import 'package:flutter/foundation.dart';

/// Platform utility functions.
///
/// Uses [defaultTargetPlatform] and [kIsWeb] exclusively — no dart:io — so
/// this file compiles on every target including web.
class PlatformUtils {
  PlatformUtils._();

  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static bool get isIOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static bool get isWeb => kIsWeb;

  static bool get isDesktop =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.linux);

  static bool get isWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  static bool get isMacOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  static bool get isLinux =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;

  static bool get isMobile => isAndroid || isIOS;

  static String get platformName {
    if (kIsWeb) return 'Web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Android';
      case TargetPlatform.iOS:
        return 'iOS';
      case TargetPlatform.windows:
        return 'Windows';
      case TargetPlatform.macOS:
        return 'macOS';
      case TargetPlatform.linux:
        return 'Linux';
      default:
        return 'Unknown';
    }
  }

  /// OS version string — only meaningful on native; returns 'Web' on web.
  static String get osVersion => kIsWeb ? 'Web' : 'Native';

  static bool get isDebugMode => kDebugMode;
  static bool get isReleaseMode => kReleaseMode;
  static bool get isProfileMode => kProfileMode;

  static int get numberOfProcessors => kIsWeb ? 1 : 4;

  static String get pathSeparator => kIsWeb ? '/' : _nativeSeparator;

  static String get _nativeSeparator =>
      defaultTargetPlatform == TargetPlatform.windows ? r'\' : '/';

  static String get locale => 'en_US';

  static bool get supportsBiometrics => isMobile;
  static bool get supportsCamera => isMobile;
  static bool get supportsGPS => isMobile;
  static bool get supportsPushNotifications => isMobile || isWeb;
  static bool get supportsFilePicker => true;
  static bool get supportsPrinting => !isWeb;
  static bool get supportsBluetooth => isMobile;

  static Future<String> getStoragePath() async => kIsWeb ? '/storage' : '/';
}
