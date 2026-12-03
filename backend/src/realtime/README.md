# Real-time Features with Socket.io

## Overview
This module implements real-time updates using Socket.io with county-based room isolation. Each county has its own room, ensuring users only receive updates relevant to their county.

## Architecture

### County-Based Rooms
```
County 1 Room: "county_1"
├── User A (Officer)
├── User B (Supervisor)
└── User C (CFO)

County 2 Room: "county_2"
├── User D (Officer)
└── User E (Supervisor)
```

### Connection Flow
```
1. Client connects to WebSocket
2. Server authenticates JWT token
3. Server extracts county_id from token
4. Server joins user to county room
5. User receives real-time updates for their county only
```

## Events

### Client → Server Events

#### `authenticate`
Authenticate WebSocket connection with JWT token.

**Payload:**
```javascript
{
  token: "jwt_token_here"
}
```

**Response:**
```javascript
{
  success: true,
  county_id: 1,
  user_id: "uuid",
  room: "county_1"
}
```

#### `join_county_room`
Explicitly join county room (auto-joined on authentication).

**Payload:**
```javascript
{
  county_id: 1
}
```

#### `leave_county_room`
Leave current county room.

**Payload:**
```javascript
{
  county_id: 1
}
```

### Server → Client Events

#### `transaction_created`
New transaction created in the county.

**Payload:**
```javascript
{
  transaction_id: "uuid",
  transaction_ref: "TXN-20230615-001",
  officer_name: "John Doe",
  ward_name: "Central Ward",
  service_name: "Parking Fee",
  amount: 500,
  payment_method: "mpesa",
  status: "pending",
  timestamp: "2023-06-15T10:30:00Z"
}
```

#### `transaction_updated`
Transaction status updated (e.g., payment completed).

**Payload:**
```javascript
{
  transaction_id: "uuid",
  status: "completed",
  mpesa_receipt: "QGH12345XY",
  amount: 500,
  service_name: "Parking Fee",
  officer_name: "John Doe",
  timestamp: "2023-06-15T10:31:00Z"
}
```

#### `dashboard_update`
Dashboard metrics updated (sent every 30 seconds).

**Payload:**
```javascript
{
  today_revenue: 125000,
  today_transactions: 45,
  pending_count: 3,
  completed_count: 42,
  timestamp: "2023-06-15T10:30:00Z"
}
```

#### `sync_status`
Offline sync status update.

**Payload:**
```javascript
{
  status: "syncing", // "syncing" | "completed" | "failed"
  synced_count: 10,
  total_count: 15,
  failed_count: 0,
  timestamp: "2023-06-15T10:30:00Z"
}
```

#### `user_activity`
User activity notification (e.g., new officer logged in).

**Payload:**
```javascript
{
  user_id: "uuid",
  user_name: "Jane Smith",
  activity: "logged_in",
  timestamp: "2023-06-15T10:30:00Z"
}
```

#### `error`
Error notification.

**Payload:**
```javascript
{
  message: "Error description",
  code: "ERROR_CODE",
  timestamp: "2023-06-15T10:30:00Z"
}
```

## Security

### Authentication
- All connections must authenticate with valid JWT token
- Token must contain `county_id` claim
- Expired tokens are rejected

### County Isolation
- Users can only join rooms for their county
- Attempts to join other county rooms are rejected
- All events are scoped to county rooms

### IP Validation
- Optional IP whitelist for production
- Rate limiting on connections
- Automatic disconnection on suspicious activity

## Usage Examples

### Backend - Emit Event
```javascript
const { getIO } = require('../config/socket');

// Emit to specific county
const io = getIO();
io.to('county_1').emit('transaction_created', {
  transaction_id: 'uuid',
  amount: 500,
  // ... other data
});

// Emit to all counties (admin broadcast)
io.emit('system_announcement', {
  message: 'System maintenance in 10 minutes'
});
```

### Frontend - Listen for Events
```javascript
import io from 'socket.io-client';

const socket = io('http://localhost:5000', {
  auth: {
    token: localStorage.getItem('jwt_token')
  }
});

// Listen for transaction updates
socket.on('transaction_updated', (data) => {
  console.log('Transaction updated:', data);
  // Update UI
});

// Listen for dashboard updates
socket.on('dashboard_update', (data) => {
  console.log('Dashboard updated:', data);
  // Update dashboard metrics
});

// Handle connection errors
socket.on('connect_error', (error) => {
  console.error('Connection error:', error);
});
```

## Room Management

### Automatic Room Management
- Users automatically join their county room on authentication
- Users automatically leave room on disconnection
- Room cleanup happens automatically

### Manual Room Management
```javascript
const countyRooms = require('./county_rooms');

// Join room
await countyRooms.joinRoom(socket, countyId, userId);

// Leave room
await countyRooms.leaveRoom(socket, countyId, userId);

// Get room members
const members = await countyRooms.getRoomMembers(countyId);

// Broadcast to room
await countyRooms.broadcastToRoom(countyId, 'event_name', data);
```

## Performance Considerations

### Connection Limits
- Max 1000 concurrent connections per county
- Automatic load balancing with Redis adapter (production)
- Connection pooling for database queries

### Event Throttling
- Dashboard updates: Max 1 per 30 seconds
- Transaction updates: Real-time (no throttling)
- Sync status: Max 1 per 5 seconds

### Memory Management
- Room data cached in Redis (production)
- Automatic cleanup of disconnected users
- Periodic garbage collection

## Monitoring

### Metrics to Track
- Active connections per county
- Events emitted per second
- Average latency
- Connection errors
- Room join/leave events

### Logging
```javascript
logger.info('Socket.io event', {
  event: 'transaction_updated',
  room: 'county_1',
  data: { transaction_id: 'uuid' }
});
```

## Testing

### Unit Tests
- Test room join/leave logic
- Test event emission
- Test authentication
- Test county isolation

### Integration Tests
- Test end-to-end event flow
- Test multiple concurrent connections
- Test reconnection logic
- Test error handling

## Deployment

### Development
```javascript
// Single server, in-memory adapter
const io = require('socket.io')(server);
```

### Production
```javascript
// Multiple servers, Redis adapter
const io = require('socket.io')(server);
const redisAdapter = require('socket.io-redis');

io.adapter(redisAdapter({
  host: 'redis-server',
  port: 6379
}));
```

## Troubleshooting

### Common Issues

1. **Connection Refused**
   - Check CORS configuration
   - Verify WebSocket port is open
   - Check firewall rules

2. **Authentication Failed**
   - Verify JWT token is valid
   - Check token expiry
   - Ensure county_id in token

3. **Events Not Received**
   - Verify user is in correct room
   - Check event name spelling
   - Verify county isolation

4. **High Latency**
   - Check network conditions
   - Monitor server load
   - Consider Redis adapter for scaling

## Files

- `index.js` - Main Socket.io setup and connection handling
- `county_rooms.js` - County room management utilities
- `../config/socket.js` - Socket.io configuration

## References

- [Socket.io Documentation](https://socket.io/docs/)
- [Socket.io Redis Adapter](https://socket.io/docs/v4/redis-adapter/)
- [JWT Authentication](https://jwt.io/)