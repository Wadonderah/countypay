import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Connectivity checker to monitor network status.
/// Uses connectivity_plus v5 (single ConnectivityResult per event).
class ConnectivityChecker {
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<ConnectivityResult>? _subscription;

  final _connectivityController = StreamController<bool>.broadcast();

  bool _isConnected = true;

  static final ConnectivityChecker _instance = ConnectivityChecker._internal();
  factory ConnectivityChecker() => _instance;
  ConnectivityChecker._internal();

  bool get isConnected => _isConnected;
  Stream<bool> get onConnectivityChanged => _connectivityController.stream;

  Future<void> initialize() async {
    await checkConnectivity();
    _subscription = _connectivity.onConnectivityChanged.listen(
      _updateFromResult,
    );
  }

  Future<bool> checkConnectivity() async {
    try {
      final result = await _connectivity.checkConnectivity();
      _updateFromResult(result);
      return _isConnected;
    } catch (_) {
      return false;
    }
  }

  void _updateFromResult(ConnectivityResult result) {
    final wasConnected = _isConnected;
    _isConnected =
        result == ConnectivityResult.mobile ||
        result == ConnectivityResult.wifi ||
        result == ConnectivityResult.ethernet;
    if (wasConnected != _isConnected) {
      _connectivityController.add(_isConnected);
    }
  }

  Future<bool> isWiFi() async {
    final result = await _connectivity.checkConnectivity();
    return result == ConnectivityResult.wifi;
  }

  Future<bool> isMobileData() async {
    final result = await _connectivity.checkConnectivity();
    return result == ConnectivityResult.mobile;
  }

  Future<bool> isEthernet() async {
    final result = await _connectivity.checkConnectivity();
    return result == ConnectivityResult.ethernet;
  }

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
      default:
        return 'None';
    }
  }

  void dispose() {
    _subscription?.cancel();
    _connectivityController.close();
  }

  Future<bool> waitForConnection({
    Duration timeout = const Duration(seconds: 30),
  }) async {
    if (_isConnected) return true;
    try {
      await _connectivityController.stream
          .firstWhere((connected) => connected)
          .timeout(timeout);
      return true;
    } on TimeoutException {
      return false;
    }
  }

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

class NoConnectionException implements Exception {
  final String message;
  NoConnectionException(this.message);

  @override
  String toString() => 'NoConnectionException: $message';
}
