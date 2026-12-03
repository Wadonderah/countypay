import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../../config/environment.dart';
import 'endpoints.dart' as api;

/// WebSocket client for real-time communication
/// Uses Socket.IO for bidirectional event-based communication
class WebSocketClient {
  IO.Socket? _socket;
  String? _currentCountyId;
  bool _isConnected = false;

  /// Singleton instance
  static final WebSocketClient _instance = WebSocketClient._internal();

  factory WebSocketClient() => _instance;

  WebSocketClient._internal();

  /// Check if connected
  bool get isConnected => _isConnected;

  /// Get current county ID
  String? get currentCountyId => _currentCountyId;

  /// Connect to WebSocket server
  Future<void> connect({String? token}) async {
    if (_isConnected) {
      return;
    }

    try {
      _socket = IO.io(
        Environment.wsBaseUrl,
        IO.OptionBuilder()
            .setTransports(['websocket'])
            .disableAutoConnect()
            .setAuth(token != null ? {'token': token} : <String, dynamic>{})
            .setExtraHeaders({
              'Authorization': token != null ? 'Bearer $token' : '',
            })
            .build(),
      );

      _socket!.onConnect((_) {
        _isConnected = true;
        print('WebSocket connected');
      });

      _socket!.onDisconnect((_) {
        _isConnected = false;
        print('WebSocket disconnected');
      });

      _socket!.onConnectError((error) {
        _isConnected = false;
        print('WebSocket connection error: $error');
      });

      _socket!.onError((error) {
        print('WebSocket error: $error');
      });

      _socket!.connect();
    } catch (e) {
      print('Failed to connect to WebSocket: $e');
      rethrow;
    }
  }

  /// Disconnect from WebSocket server
  Future<void> disconnect() async {
    if (_socket != null) {
      if (_currentCountyId != null) {
        leaveCountyRoom(_currentCountyId!);
      }
      _socket!.disconnect();
      _socket!.dispose();
      _socket = null;
      _isConnected = false;
      _currentCountyId = null;
    }
  }

  /// Join a county-specific room
  void joinCountyRoom(String countyId) {
    if (_socket == null || !_isConnected) {
      print('Cannot join room: WebSocket not connected');
      return;
    }

    // Leave current room if any
    if (_currentCountyId != null && _currentCountyId != countyId) {
      leaveCountyRoom(_currentCountyId!);
    }

    _socket!.emit(api.Endpoints.wsJoinCountyRoom, {'county_id': countyId});
    _currentCountyId = countyId;
    print('Joined county room: $countyId');
  }

  /// Leave a county-specific room
  void leaveCountyRoom(String countyId) {
    if (_socket == null || !_isConnected) {
      return;
    }

    _socket!.emit(api.Endpoints.wsLeaveCountyRoom, {'county_id': countyId});
    if (_currentCountyId == countyId) {
      _currentCountyId = null;
    }
    print('Left county room: $countyId');
  }

  /// Listen for an event
  void on(String event, Function(dynamic) callback) {
    if (_socket == null) {
      print('Cannot listen to event: WebSocket not initialized');
      return;
    }

    _socket!.on(event, callback);
  }

  /// Remove event listener
  void off(String event, [Function(dynamic)? callback]) {
    if (_socket == null) {
      return;
    }

    if (callback != null) {
      _socket!.off(event, callback);
    } else {
      _socket!.off(event);
    }
  }

  /// Emit an event
  void emit(String event, [dynamic data]) {
    if (_socket == null || !_isConnected) {
      print('Cannot emit event: WebSocket not connected');
      return;
    }

    _socket!.emit(event, data);
  }

  /// Listen for transaction created events
  void onTransactionCreated(Function(Map<String, dynamic>) callback) {
    on(api.Endpoints.wsTransactionCreated, (data) {
      if (data is Map<String, dynamic>) {
        callback(data);
      }
    });
  }

  /// Listen for transaction updated events
  void onTransactionUpdated(Function(Map<String, dynamic>) callback) {
    on(api.Endpoints.wsTransactionUpdated, (data) {
      if (data is Map<String, dynamic>) {
        callback(data);
      }
    });
  }

  /// Listen for sync status events
  void onSyncStatus(Function(Map<String, dynamic>) callback) {
    on(api.Endpoints.wsSyncStatus, (data) {
      if (data is Map<String, dynamic>) {
        callback(data);
      }
    });
  }

  /// Listen for dashboard update events
  void onDashboardUpdate(Function(Map<String, dynamic>) callback) {
    on(api.Endpoints.wsDashboardUpdate, (data) {
      if (data is Map<String, dynamic>) {
        callback(data);
      }
    });
  }

  /// Remove transaction created listener
  void offTransactionCreated([Function(dynamic)? callback]) {
    off(api.Endpoints.wsTransactionCreated, callback);
  }

  /// Remove transaction updated listener
  void offTransactionUpdated([Function(dynamic)? callback]) {
    off(api.Endpoints.wsTransactionUpdated, callback);
  }

  /// Remove sync status listener
  void offSyncStatus([Function(dynamic)? callback]) {
    off(api.Endpoints.wsSyncStatus, callback);
  }

  /// Remove dashboard update listener
  void offDashboardUpdate([Function(dynamic)? callback]) {
    off(api.Endpoints.wsDashboardUpdate, callback);
  }

  /// Reconnect to WebSocket
  Future<void> reconnect({String? token}) async {
    await disconnect();
    await connect(token: token);

    // Rejoin county room if was in one
    if (_currentCountyId != null) {
      joinCountyRoom(_currentCountyId!);
    }
  }

  /// Update authentication token
  void updateToken(String token) {
    if (_socket != null) {
      _socket!.io.options?['extraHeaders'] = {'Authorization': 'Bearer $token'};
    }
  }
}

// Made with Bob
