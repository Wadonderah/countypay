import 'dart:io';
import 'package:flutter/foundation.dart';

/// Platform utility functions
class PlatformUtils {
  PlatformUtils._();

  /// Check if running on Android
  static bool get isAndroid => !kIsWeb && Platform.isAndroid;

  /// Check if running on iOS
  static bool get isIOS => !kIsWeb && Platform.isIOS;

  /// Check if running on Web
  static bool get isWeb => kIsWeb;

  /// Check if running on Desktop (Windows, macOS, Linux)
  static bool get isDesktop =>
      !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

  /// Check if running on Windows
  static bool get isWindows => !kIsWeb && Platform.isWindows;

  /// Check if running on macOS
  static bool get isMacOS => !kIsWeb && Platform.isMacOS;

  /// Check if running on Linux
  static bool get isLinux => !kIsWeb && Platform.isLinux;

  /// Check if running on Mobile (Android or iOS)
  static bool get isMobile => isAndroid || isIOS;

  /// Get platform name
  static String get platformName {
    if (kIsWeb) return 'Web';
    if (Platform.isAndroid) return 'Android';
    if (Platform.isIOS) return 'iOS';
    if (Platform.isWindows) return 'Windows';
    if (Platform.isMacOS) return 'macOS';
    if (Platform.isLinux) return 'Linux';
    return 'Unknown';
  }

  /// Get operating system version
  static String get osVersion {
    if (kIsWeb) return 'Web';
    return Platform.operatingSystemVersion;
  }

  /// Check if running in debug mode
  static bool get isDebugMode => kDebugMode;

  /// Check if running in release mode
  static bool get isReleaseMode => kReleaseMode;

  /// Check if running in profile mode
  static bool get isProfileMode => kProfileMode;

  /// Get number of processors
  static int get numberOfProcessors {
    if (kIsWeb) return 1;
    return Platform.numberOfProcessors;
  }

  /// Get path separator for current platform
  static String get pathSeparator {
    if (kIsWeb) return '/';
    return Platform.pathSeparator;
  }

  /// Get locale
  static String get locale {
    if (kIsWeb) return 'en_US';
    return Platform.localeName;
  }

  /// Check if platform supports biometric authentication
  static bool get supportsBiometrics => isMobile;

  /// Check if platform supports camera
  static bool get supportsCamera => isMobile;

  /// Check if platform supports GPS
  static bool get supportsGPS => isMobile;

  /// Check if platform supports push notifications
  static bool get supportsPushNotifications => isMobile || isWeb;

  /// Check if platform supports file picker
  static bool get supportsFilePicker => true;

  /// Check if platform supports printing
  static bool get supportsPrinting => !isWeb;

  /// Check if platform supports bluetooth
  static bool get supportsBluetooth => isMobile;

  /// Get platform-specific storage path
  static Future<String> getStoragePath() async {
    if (kIsWeb) {
      return '/storage';
    }
    // This would typically use path_provider
    return Platform.environment['HOME'] ?? '/';
  }
}

// Made with Bob
