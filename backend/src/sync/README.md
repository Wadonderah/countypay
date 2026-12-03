# Offline Sync Service

## Overview
This module handles synchronization of offline transactions from mobile devices to the server. It processes batch uploads, handles conflicts, validates data integrity, and ensures county isolation.

## Architecture

### Sync Flow
```
Mobile Device (Offline)
├── Create transactions locally
├── Queue in local database
└── Wait for connectivity

Mobile Device (Online)
├── Detect connectivity
├── Batch transactions (max 50 per request)
├── Upload to server
└── Receive sync results

Server
├── Validate batch
├── Check county isolation
├── Process each transaction
├── Handle conflicts
├── Update sync queue
└── Return results
```

## Sync Queue States

### Transaction States
- **pending** - Waiting to be synced
- **syncing** - Currently being processed
- **synced** - Successfully synced to server
- **failed** - Sync failed (will retry)
- **conflict** - Data conflict detected (manual resolution needed)

### Retry Logic
- Max retries: 3
- Backoff: Exponential (1min, 5min, 15min)
- After max retries: Mark as failed, require manual intervention

## API Endpoints

### POST /api/sync/batch
Upload batch of offline transactions.

**Request:**
```json
{
  "transactions": [
    {
      "local_id": "uuid-local-1",
      "transaction_ref": "TXN-20230615-001",
      "service_id": "uuid",
      "ward_id": "uuid",
      "amount": 500,
      "payment_method": "cash",
      "payer_name": "John Doe",
      "payer_phone": "254712345678",
      "notes": "Parking fee",
      "created_at": "2023-06-15T10:30:00Z",
      "device_id": "device-uuid"
    }
  ],
  "device_info": {
    "device_id": "device-uuid",
    "app_version": "1.0.0",
    "platform": "android"
  }
}
```

**Response:**
```json
{
  "success": true,
  "synced_count": 45,
  "failed_count": 5,
  "results": [
    {
      "local_id": "uuid-local-1",
      "status": "synced",
      "server_id": "uuid-server-1",
      "transaction_ref": "TXN-20230615-001"
    },
    {
      "local_id": "uuid-local-2",
      "status": "failed",
      "error": "Duplicate transaction reference",
      "error_code": "DUPLICATE_REF"
    }
  ]
}
```

### GET /api/sync/status
Get sync queue status for current user.

**Response:**
```json
{
  "success": true,
  "pending_count": 10,
  "syncing_count": 2,
  "failed_count": 1,
  "last_sync": "2023-06-15T10:30:00Z"
}
```

### POST /api/sync/retry/:syncQueueId
Retry failed sync item.

**Response:**
```json
{
  "success": true,
  "status": "synced",
  "server_id": "uuid"
}
```

## Conflict Resolution

### Conflict Types

#### 1. Duplicate Transaction Reference
**Scenario:** Transaction ref already exists in database
**Resolution:** Generate new reference, sync with new ref
**Action:** Auto-resolve

#### 2. Service Not Found
**Scenario:** Service ID doesn't exist on server
**Resolution:** Map to default service or reject
**Action:** Manual resolution required

#### 3. Ward Mismatch
**Scenario:** Ward doesn't belong to user's county
**Resolution:** Reject transaction
**Action:** Auto-reject

#### 4. Amount Mismatch
**Scenario:** Amount doesn't match service fee
**Resolution:** Accept if within tolerance (±10%)
**Action:** Auto-resolve with warning

#### 5. Timestamp Too Old
**Scenario:** Transaction older than 30 days
**Resolution:** Accept but flag for review
**Action:** Auto-resolve with flag

### Conflict Handling Strategy
```javascript
if (conflict.type === 'DUPLICATE_REF') {
  // Auto-resolve: Generate new reference
  transaction.transaction_ref = generateUniqueRef();
  await saveTransaction(transaction);
} else if (conflict.type === 'SERVICE_NOT_FOUND') {
  // Manual resolution required
  await markAsConflict(transaction, conflict);
} else if (conflict.type === 'WARD_MISMATCH') {
  // Auto-reject: County isolation violation
  await rejectTransaction(transaction, 'County isolation violation');
}
```

## Data Validation

### Required Fields
- `service_id` - Must exist and belong to county
- `ward_id` - Must exist and belong to county
- `amount` - Must be positive number
- `payment_method` - Must be valid (cash/mpesa/card)
- `created_at` - Must be valid timestamp

### Optional Fields
- `payer_name` - String, max 100 chars
- `payer_phone` - Valid phone format
- `notes` - String, max 500 chars
- `receipt_number` - String, max 50 chars

### County Isolation Validation
```javascript
// Verify service belongs to user's county
const service = await RevenueService.findById(service_id);
if (service.county_id !== user.county_id) {
  throw new Error('Service not found in your county');
}

// Verify ward belongs to user's county
const ward = await Ward.findById(ward_id);
if (ward.county_id !== user.county_id) {
  throw new Error('Ward not found in your county');
}
```

## Performance Optimization

### Batch Processing
- Max batch size: 50 transactions
- Process in parallel: 5 concurrent transactions
- Timeout per transaction: 10 seconds
- Total batch timeout: 2 minutes

### Database Optimization
- Use transactions for batch inserts
- Bulk insert when possible
- Index on transaction_ref for duplicate checks
- Index on county_id for isolation queries

### Caching
- Cache service data (5 minutes)
- Cache ward data (5 minutes)
- Cache user permissions (1 minute)

## Error Handling

### Error Codes
- `DUPLICATE_REF` - Transaction reference already exists
- `SERVICE_NOT_FOUND` - Service ID not found
- `WARD_NOT_FOUND` - Ward ID not found
- `INVALID_AMOUNT` - Amount validation failed
- `COUNTY_MISMATCH` - County isolation violation
- `VALIDATION_ERROR` - General validation error
- `DATABASE_ERROR` - Database operation failed
- `TIMEOUT` - Operation timeout

### Error Response Format
```json
{
  "success": false,
  "error": "Error message",
  "error_code": "ERROR_CODE",
  "details": {
    "field": "field_name",
    "value": "invalid_value"
  }
}
```

## Monitoring & Logging

### Metrics to Track
- Sync requests per hour
- Average batch size
- Success rate
- Conflict rate by type
- Average processing time
- Failed syncs by error code

### Logging
```javascript
logger.info('Batch sync started', {
  user_id,
  county_id,
  batch_size,
  device_id
});

logger.info('Transaction synced', {
  local_id,
  server_id,
  transaction_ref,
  amount
});

logger.warn('Conflict detected', {
  local_id,
  conflict_type,
  details
});

logger.error('Sync failed', {
  local_id,
  error,
  retry_count
});
```

## Security Considerations

### Authentication
- All sync endpoints require valid JWT
- Token must contain county_id
- Expired tokens rejected

### County Isolation
- All transactions validated against user's county
- Cross-county data access blocked
- Service and ward IDs validated

### Rate Limiting
- Max 10 sync requests per minute per user
- Max 100 transactions per hour per user
- Automatic throttling on abuse

### Data Integrity
- Transaction references must be unique
- Amounts must match service fees (within tolerance)
- Timestamps must be reasonable (not future, not too old)

## Testing

### Unit Tests
- Test conflict detection
- Test validation logic
- Test county isolation
- Test error handling

### Integration Tests
- Test batch upload
- Test concurrent syncs
- Test retry logic
- Test real-time notifications

### Load Tests
- 100 concurrent users
- 50 transactions per batch
- Measure response time
- Check database performance

## Usage Examples

### Client-Side Sync
```javascript
// Collect pending transactions
const pendingTransactions = await localDB.getPendingTransactions();

// Batch upload
const response = await fetch('/api/sync/batch', {
  method: 'POST',
  headers: {
    'Authorization': `Bearer ${token}`,
    'Content-Type': 'application/json'
  },
  body: JSON.stringify({
    transactions: pendingTransactions,
    device_info: {
      device_id: deviceId,
      app_version: '1.0.0',
      platform: 'android'
    }
  })
});

const result = await response.json();

// Update local database
for (const item of result.results) {
  if (item.status === 'synced') {
    await localDB.markAsSynced(item.local_id, item.server_id);
  } else {
    await localDB.markAsFailed(item.local_id, item.error);
  }
}
```

### Server-Side Processing
```javascript
const syncController = require('./sync_controller');

// Process batch
const result = await syncController.processBatch({
  transactions: batchData,
  user: req.user,
  device_info: req.body.device_info
});

// Emit real-time update
io.to(`county_${req.user.county_id}`).emit('sync_status', {
  status: 'completed',
  synced_count: result.synced_count,
  failed_count: result.failed_count
});
```

## Troubleshooting

### Common Issues

1. **High Conflict Rate**
   - Check service/ward data consistency
   - Verify mobile app has latest data
   - Review conflict resolution rules

2. **Slow Sync Performance**
   - Reduce batch size
   - Check database indexes
   - Monitor server load

3. **Frequent Timeouts**
   - Increase timeout limits
   - Optimize database queries
   - Check network connectivity

4. **County Isolation Violations**
   - Verify JWT token generation
   - Check middleware configuration
   - Review user permissions

## Files

- `sync_controller.js` - Main sync processing logic
- `../controllers/syncController.js` - HTTP request handlers
- `../routes/sync.js` - Route definitions
- `../models/SyncQueue.js` - Sync queue database model

## References

- [Offline-First Architecture](https://offlinefirst.org/)
- [Conflict Resolution Strategies](https://martin.kleppmann.com/papers/crdt-survey.pdf)
- [Database Transactions](https://www.postgresql.org/docs/current/tutorial-transactions.html)