import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Connectivity checker to monitor network status
/// Uses connectivity_plus package to detect online/offline state
class ConnectivityChecker {
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<ConnectivityResult>? _subscription;

  /// Stream controller for connectivity status
  final _connectivityController = StreamController<bool>.broadcast();

  /// Current connectivity status
  bool _isConnected = true;

  /// Singleton instance
  static final ConnectivityChecker _instance = ConnectivityChecker._internal();

  factory ConnectivityChecker() => _instance;

  ConnectivityChecker._internal();

  /// Get current connectivity status
  bool get isConnected => _isConnected;

  /// Stream of connectivity status changes
  Stream<bool> get onConnectivityChanged => _connectivityController.stream;

  /// Initialize connectivity monitoring
  Future<void> initialize() async {
    // Check initial connectivity
    await checkConnectivity();

    // Listen for connectivity changes
    _subscription = _connectivity.onConnectivityChanged.listen((
      ConnectivityResult result,
    ) {
      _updateConnectivityStatus([result]);
    });
  }

  /// Check current connectivity
  Future<bool> checkConnectivity() async {
    try {
      final result = await _connectivity.checkConnectivity();
      _updateConnectivityStatus([result]);
      return _isConnected;
    } catch (e) {
      print('Error checking connectivity: $e');
      return false;
    }
  }

  /// Update connectivity status based on results
  void _updateConnectivityStatus(List<ConnectivityResult> results) {
    final wasConnected = _isConnected;

    // Check if any connection type is available
    _isConnected = results.any(
      (result) =>
          result == ConnectivityResult.mobile ||
          result == ConnectivityResult.wifi ||
          result == ConnectivityResult.ethernet,
    );

    // Notify listeners if status changed
    if (wasConnected != _isConnected) {
      _connectivityController.add(_isConnected);
      print('Connectivity changed: ${_isConnected ? "Online" : "Offline"}');
    }
  }

  /// Check if connected via WiFi
  Future<bool> isWiFi() async {
    final result = await _connectivity.checkConnectivity();
    return result == ConnectivityResult.wifi;
  }

  /// Check if connected via mobile data
  Future<bool> isMobile() async {
    final result = await _connectivity.checkConnectivity();
    return result == ConnectivityResult.mobile;
  }

  /// Check if connected via ethernet
  Future<bool> isEthernet() async {
    final result = await _connectivity.checkConnectivity();
    return result == ConnectivityResult.ethernet;
  }

  /// Get connection type as string
  Future<String> getConnectionType() async {
    final result = await _connectivity.checkConnectivity();

    switch (result) {
      case ConnectivityResult.wifi:
        return 'WiFi';
      case ConnectivityResult.mobile:
        return 'Mobile';
      case ConnectivityResult.ethernet:
        return 'Ethernet';
      case ConnectivityResult.vpn:
        return 'VPN';
      case ConnectivityResult.bluetooth:
        return 'Bluetooth';
      case ConnectivityResult.none:
      default:
        return 'None';
    }
  }

  /// Dispose resources
  void dispose() {
    _subscription?.cancel();
    _connectivityController.close();
  }

  /// Wait for connection
  /// Returns true if connected within timeout, false otherwise
  Future<bool> waitForConnection({
    Duration timeout = const Duration(seconds: 30),
  }) async {
    if (_isConnected) return true;

    try {
      await _connectivityController.stream
          .firstWhere((isConnected) => isConnected)
          .timeout(timeout);
      return true;
    } on TimeoutException {
      return false;
    }
  }

  /// Execute a function when connected
  /// If offline, waits for connection or timeout
  Future<T?> executeWhenConnected<T>(
    Future<T> Function() function, {
    Duration timeout = const Duration(seconds: 30),
  }) async {
    if (!_isConnected) {
      final connected = await waitForConnection(timeout: timeout);
      if (!connected) {
        throw NoConnectionException('No internet connection available');
      }
    }

    return await function();
  }
}

/// Exception thrown when no connection is available
class NoConnectionException implements Exception {
  final String message;

  NoConnectionException(this.message);

  @override
  String toString() => 'NoConnectionException: $message';
}

// Made with Bob
