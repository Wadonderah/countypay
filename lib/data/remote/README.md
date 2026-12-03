# Remote API - HTTP Client & WebSocket

This directory contains the remote API implementation using Dio for HTTP requests and Socket.IO for real-time communication.

## Overview

The remote API layer handles all communication with the backend server, including:
- RESTful API calls
- JWT token management and refresh
- WebSocket connections for real-time updates
- Error handling and retry logic
- Request/response interceptors

## Architecture

### Core Components
- **api_client.dart** - Dio HTTP client with interceptors
- **endpoints.dart** - API endpoint constants
- **refresh_token_interceptor.dart** - Automatic JWT token refresh
- **websocket_client.dart** - Socket.IO client for real-time updates

## API Client

The API client is built on Dio and provides:
- Automatic token injection
- Token refresh on 401 errors
- Request/response logging
- Error handling
- Timeout configuration
- Retry logic for failed requests

### Usage Example

```dart
final apiClient = ApiClient();

// GET request
final response = await apiClient.get('/api/transactions');

// POST request
final response = await apiClient.post(
  '/api/transactions',
  data: {'amount': 500, 'service_id': '123'},
);

// PUT request
final response = await apiClient.put(
  '/api/transactions/123',
  data: {'status': 'completed'},
);

// DELETE request
final response = await apiClient.delete('/api/transactions/123');
```

## Endpoints

All API endpoints are defined as constants in `endpoints.dart`:

### Authentication Endpoints
- `POST /api/auth/login` - User login
- `POST /api/auth/register` - User registration
- `POST /api/auth/refresh` - Refresh access token
- `POST /api/auth/logout` - User logout

### Transaction Endpoints
- `GET /api/transactions` - List transactions
- `POST /api/transactions` - Create transaction
- `GET /api/transactions/:id` - Get transaction by ID
- `PUT /api/transactions/:id` - Update transaction
- `DELETE /api/transactions/:id` - Delete transaction

### Dashboard Endpoints
- `GET /api/dashboard/summary` - Get dashboard summary
- `GET /api/dashboard/revenue-chart` - Get revenue chart data

### Sync Endpoints
- `POST /api/sync/batch` - Batch upload offline transactions

### Service Endpoints
- `GET /api/services` - List revenue services
- `POST /api/services` - Create service (CFO only)
- `PUT /api/services/:id` - Update service (CFO only)
- `DELETE /api/services/:id` - Delete service (CFO only)

### Ward Endpoints
- `GET /api/wards` - List wards

### M-Pesa Endpoints
- `POST /api/mpesa/stk-push` - Initiate STK push
- `POST /api/mpesa/callback` - M-Pesa callback (internal)

## Token Refresh

The `RefreshTokenInterceptor` automatically handles token refresh:

1. Intercepts 401 Unauthorized responses
2. Attempts to refresh the access token
3. Retries the original request with new token
4. Logs out user if refresh fails

### Flow
```
Request → 401 Error → Refresh Token → Retry Request → Success
                    ↓
                  Refresh Failed → Logout
```

## WebSocket Client

The WebSocket client uses Socket.IO for real-time updates:

### Features
- Auto-reconnection on disconnect
- County-specific rooms for data isolation
- Event-based communication
- Connection state management

### Events

#### Client → Server
- `join_county_room` - Join county-specific room
- `leave_county_room` - Leave county room

#### Server → Client
- `transaction_created` - New transaction created
- `transaction_updated` - Transaction updated
- `sync_status` - Sync status update
- `dashboard_update` - Dashboard data updated

### Usage Example

```dart
final wsClient = WebSocketClient();

// Connect
await wsClient.connect();

// Join county room
wsClient.joinCountyRoom('county-123');

// Listen for events
wsClient.on('transaction_created', (data) {
  print('New transaction: $data');
});

// Disconnect
await wsClient.disconnect();
```

## Error Handling

The API client handles various error scenarios:

### Network Errors
- Connection timeout
- No internet connection
- DNS resolution failure

### HTTP Errors
- 400 Bad Request - Validation errors
- 401 Unauthorized - Invalid/expired token
- 403 Forbidden - Insufficient permissions
- 404 Not Found - Resource not found
- 500 Internal Server Error - Server error

### Custom Error Classes
```dart
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic data;
}

class NetworkException implements Exception {
  final String message;
}

class UnauthorizedException implements Exception {
  final String message;
}
```

## Configuration

### Base URL
Set in environment configuration:
```dart
const String baseUrl = 'http://localhost:3000';
const String wsUrl = 'ws://localhost:3000';
```

### Timeouts
- Connect timeout: 30 seconds
- Receive timeout: 30 seconds
- Send timeout: 30 seconds

### Retry Policy
- Max retries: 3
- Retry delay: Exponential backoff (1s, 2s, 4s)
- Retry on: Network errors, 5xx errors

## Security

### Token Storage
- Access tokens stored in memory
- Refresh tokens stored in secure storage
- Tokens cleared on logout

### HTTPS
- Production uses HTTPS only
- Certificate pinning (optional)
- TLS 1.2+ required

## Testing

### Mock API Client
```dart
class MockApiClient extends ApiClient {
  @override
  Future<Response> get(String path) async {
    return Response(
      data: {'mock': 'data'},
      statusCode: 200,
    );
  }
}
```

### Integration Tests
- Test all endpoints
- Test error scenarios
- Test token refresh flow
- Test WebSocket events

## Performance

### Caching
- Response caching for GET requests
- Cache invalidation on mutations
- ETags support

### Compression
- GZIP compression enabled
- Reduces bandwidth usage

### Connection Pooling
- Reuses HTTP connections
- Reduces latency

## Monitoring

### Logging
- Request/response logging in debug mode
- Error logging in production
- Performance metrics

### Analytics
- Track API call success/failure rates
- Monitor response times
- Track token refresh frequency

## References

- [Dio Documentation](https://pub.dev/packages/dio)
- [Socket.IO Client](https://pub.dev/packages/socket_io_client)
- [Backend API Documentation](../../../backend/README.md)