# Data Flow Documentation

## Table of Contents
1. [Overview](#overview)
2. [Authentication Flow](#authentication-flow)
3. [Transaction Creation Flow](#transaction-creation-flow)
4. [Offline Sync Flow](#offline-sync-flow)
5. [Real-Time Update Flow](#real-time-update-flow)
6. [M-Pesa Payment Flow](#m-pesa-payment-flow)
7. [Dashboard Data Flow](#dashboard-data-flow)
8. [Error Handling Flow](#error-handling-flow)

---

## Overview

This document describes the data flow patterns in the County Revenue Collection System, covering both online and offline scenarios, real-time updates, and payment processing.

**Key Principles**:
- **Offline-First**: All data operations work offline by default
- **Automatic Sync**: Background synchronization when online
- **Real-Time Updates**: Live dashboard updates via WebSocket
- **County Isolation**: All data filtered by county_id at every layer

---

## Authentication Flow

### Login Flow (Online)

```
┌──────────┐                                           ┌──────────┐
│  Flutter │                                           │  Backend │
│   App    │                                           │  Server  │
└────┬─────┘                                           └────┬─────┘
     │                                                       │
     │ 1. User enters credentials                           │
     │    - Email: officer@nairobi.ke                       │
     │    - Password: ********                              │
     │                                                       │
     │ 2. POST /api/auth/login                              │
     │    { email, password }                               │
     ├──────────────────────────────────────────────────────>│
     │                                                       │
     │                                   3. Validate credentials
     │                                      - Query users table
     │                                      - Compare password hash
     │                                      - Check user status
     │                                                       │
     │                                   4. Generate tokens │
     │                                      - Access Token (15min)
     │                                        {               │
     │                                          user_id: 123,│
     │                                          county_id: 47,
     │                                          role: "officer",
     │                                          ward_id: 5    │
     │                                        }               │
     │                                      - Refresh Token (7d)
     │                                                       │
     │                                   5. Store refresh token
     │                                      in database       │
     │                                                       │
     │ 6. Return tokens + user data                         │
     │<──────────────────────────────────────────────────────┤
     │    {                                                  │
     │      accessToken: "eyJhbGc...",                      │
     │      refreshToken: "dGhpc2lz...",                    │
     │      user: { id, email, role, county_id, ward_id }   │
     │    }                                                  │
     │                                                       │
     │ 7. Store tokens securely                             │
     │    - flutter_secure_storage                          │
     │    - Encrypted storage                               │
     │                                                       │
     │ 8. Store user data in local DB                       │
     │    - Drift database                                  │
     │    - Cache for offline access                        │
     │                                                       │
     │ 9. Navigate to dashboard                             │
     │                                                       │
```

### Token Refresh Flow

```
┌──────────┐                                           ┌──────────┐
│  Flutter │                                           │  Backend │
│   App    │                                           │  Server  │
└────┬─────┘                                           └────┬─────┘
     │                                                       │
     │ 1. API request with expired access token             │
     ├──────────────────────────────────────────────────────>│
     │                                                       │
     │ 2. 401 Unauthorized                                  │
     │    { error: "Token expired" }                        │
     │<──────────────────────────────────────────────────────┤
     │                                                       │
     │ 3. Dio interceptor catches 401                       │
     │    - Retrieve refresh token from secure storage      │
     │                                                       │
     │ 4. POST /api/auth/refresh                            │
     │    { refreshToken: "dGhpc2lz..." }                   │
     ├──────────────────────────────────────────────────────>│
     │                                                       │
     │                                   5. Validate refresh token
     │                                      - Check database │
     │                                      - Verify not expired
     │                                      - Verify not revoked
     │                                                       │
     │                                   6. Generate new access token
     │                                                       │
     │ 7. Return new access token                           │
     │<──────────────────────────────────────────────────────┤
     │    { accessToken: "eyJhbGc..." }                     │
     │                                                       │
     │ 8. Update stored access token                        │
     │                                                       │
     │ 9. Retry original request with new token             │
     ├──────────────────────────────────────────────────────>│
     │                                                       │
     │ 10. Success response                                 │
     │<──────────────────────────────────────────────────────┤
     │                                                       │
```

---

## Transaction Creation Flow

### Online Transaction Flow

```
┌──────────┐                                           ┌──────────┐
│  Officer │                                           │  Backend │
│   App    │                                           │  Server  │
└────┬─────┘                                           └────┬─────┘
     │                                                       │
     │ 1. Officer fills transaction form                    │
     │    - Select service (e.g., "Business Permit")        │
     │    - Enter amount: KES 5,000                         │
     │    - Enter payer details                             │
     │    - Select payment method: M-Pesa                   │
     │                                                       │
     │ 2. Save to local Drift database                      │
     │    - Generate local UUID                             │
     │    - Status: pending_sync                            │
     │    - Timestamp: current time                         │
     │                                                       │
     │ 3. Check network connectivity                        │
     │    - connectivity_plus package                       │
     │    - Result: ONLINE                                  │
     │                                                       │
     │ 4. POST /api/transactions                            │
     │    Authorization: Bearer <accessToken>               │
     │    {                                                 │
     │      service_id: 15,                                 │
     │      amount: 5000,                                   │
     │      payment_method: "mpesa",                        │
     │      payer_name: "John Doe",                         │
     │      payer_phone: "254712345678",                    │
     │      local_id: "uuid-123"                            │
     │    }                                                 │
     ├──────────────────────────────────────────────────────>│
     │                                                       │
     │                                   5. Auth middleware │
     │                                      - Verify JWT    │
     │                                      - Extract county_id: 47
     │                                      - Extract user_id: 123
     │                                      - Extract ward_id: 5
     │                                                       │
     │                                   6. Validate request│
     │                                      - Check service exists
     │                                      - Verify amount  │
     │                                      - Validate phone │
     │                                                       │
     │                                   7. Generate transaction_ref
     │                                      - Format: TXN-47-20260610-001
     │                                                       │
     │                                   8. Insert to database
     │                                      INSERT INTO transactions
     │                                      (county_id, officer_id,
     │                                       ward_id, service_id,
     │                                       amount, payment_method,
     │                                       transaction_ref, status)
     │                                      VALUES (47, 123, 5, 15,
     │                                              5000, 'mpesa',
     │                                              'TXN-47-...', 'pending')
     │                                                       │
     │                                   9. Emit Socket.io event
     │                                      - Room: county_47 │
     │                                      - Event: new_transaction
     │                                      - Data: transaction details
     │                                                       │
     │ 10. Return transaction data                          │
     │<──────────────────────────────────────────────────────┤
     │     {                                                 │
     │       id: 456,                                        │
     │       transaction_ref: "TXN-47-20260610-001",        │
     │       status: "pending",                             │
     │       created_at: "2026-06-10T19:30:00Z"             │
     │     }                                                 │
     │                                                       │
     │ 11. Update local database                            │
     │     - Update with server ID                          │
     │     - Status: synced                                 │
     │     - Store transaction_ref                          │
     │                                                       │
     │ 12. Show success message                             │
     │     - Display transaction_ref                        │
     │     - Option to generate receipt                     │
     │                                                       │
```

### Offline Transaction Flow

```
┌──────────┐
│  Officer │
│   App    │
└────┬─────┘
     │
     │ 1. Officer fills transaction form
     │    (Same as online flow)
     │
     │ 2. Save to local Drift database
     │    - Generate local UUID
     │    - Status: pending_sync
     │    - Timestamp: current time
     │
     │ 3. Check network connectivity
     │    - connectivity_plus package
     │    - Result: OFFLINE
     │
     │ 4. Add to sync queue
     │    INSERT INTO sync_queue
     │    (transaction_id, payload, status, retry_count)
     │    VALUES (local_uuid, json_data, 'pending', 0)
     │
     │ 5. Show offline indicator
     │    - "Transaction saved offline"
     │    - "Will sync when online"
     │
     │ 6. Background sync listener
     │    - Listen for connectivity changes
     │    - When online: trigger sync
     │
```

---

## Offline Sync Flow

### Batch Sync Process

```
┌──────────┐                                           ┌──────────┐
│  Flutter │                                           │  Backend │
│   App    │                                           │  Server  │
└────┬─────┘                                           └────┬─────┘
     │                                                       │
     │ 1. Connectivity change detected                      │
     │    - From OFFLINE to ONLINE                          │
     │                                                       │
     │ 2. Query sync queue                                  │
     │    SELECT * FROM sync_queue                          │
     │    WHERE status = 'pending'                          │
     │    ORDER BY created_at ASC                           │
     │    LIMIT 50                                          │
     │                                                       │
     │ 3. Prepare batch payload                             │
     │    - Group transactions                              │
     │    - Include local IDs                               │
     │    - Add metadata                                    │
     │                                                       │
     │ 4. POST /api/sync/batch                              │
     │    Authorization: Bearer <accessToken>               │
     │    {                                                 │
     │      transactions: [                                 │
     │        { local_id: "uuid-1", ... },                 │
     │        { local_id: "uuid-2", ... },                 │
     │        ...                                           │
     │      ]                                               │
     │    }                                                 │
     ├──────────────────────────────────────────────────────>│
     │                                                       │
     │                                   5. Process batch   │
     │                                      - Validate each transaction
     │                                      - Check for duplicates
     │                                      - Insert to database
     │                                      - Generate transaction_refs
     │                                                       │
     │                                   6. Build response  │
     │                                      - Map local_id to server_id
     │                                      - Include errors if any
     │                                                       │
     │ 7. Return sync results                               │
     │<──────────────────────────────────────────────────────┤
     │    {                                                  │
     │      success: [                                       │
     │        { local_id: "uuid-1", server_id: 456, ... }, │
     │        { local_id: "uuid-2", server_id: 457, ... }  │
     │      ],                                               │
     │      errors: [                                        │
     │        { local_id: "uuid-3", error: "Duplicate" }   │
     │      ]                                                │
     │    }                                                  │
     │                                                       │
     │ 8. Update local database                             │
     │    - Update successful transactions                  │
     │    - Mark as synced                                  │
     │    - Store server IDs                                │
     │    - Update sync_queue status                        │
     │                                                       │
     │ 9. Handle errors                                     │
     │    - Increment retry_count                           │
     │    - Schedule retry (exponential backoff)            │
     │    - Max retries: 5                                  │
     │                                                       │
     │ 10. Show sync status                                 │
     │     - "Synced X transactions"                        │
     │     - "Y transactions pending"                       │
     │                                                       │
```

---

## Real-Time Update Flow

### Dashboard Live Updates

```
┌──────────┐                                           ┌──────────┐
│  CFO     │                                           │  Backend │
│Dashboard │                                           │  Server  │
└────┬─────┘                                           └────┬─────┘
     │                                                       │
     │ 1. Dashboard loads                                   │
     │    - Fetch initial data via REST API                 │
     │    - Display charts and summaries                    │
     │                                                       │
     │ 2. Establish WebSocket connection                    │
     │    - socket_io_client package                        │
     │    - URL: ws://server:3000                           │
     │    - Auth: JWT token in handshake                    │
     ├──────────────────────────────────────────────────────>│
     │                                                       │
     │                                   3. Verify JWT      │
     │                                      - Extract county_id: 47
     │                                      - Extract user_id: 789
     │                                                       │
     │                                   4. Join county room│
     │                                      - socket.join('county_47')
     │                                                       │
     │ 5. Connection established                            │
     │<──────────────────────────────────────────────────────┤
     │    { status: "connected", room: "county_47" }        │
     │                                                       │
     │ 6. Listen for events                                 │
     │    - new_transaction                                 │
     │    - transaction_updated                             │
     │    - payment_completed                               │
     │                                                       │
     │                                                       │
     │                    [Officer creates transaction]     │
     │                                                       │
     │                                   7. Emit to room    │
     │                                      io.to('county_47')
     │                                        .emit('new_transaction', data)
     │                                                       │
     │ 8. Receive real-time event                           │
     │<──────────────────────────────────────────────────────┤
     │    Event: new_transaction                            │
     │    Data: {                                           │
     │      transaction_ref: "TXN-47-...",                  │
     │      amount: 5000,                                   │
     │      ward_id: 5,                                     │
     │      officer_id: 123                                 │
     │    }                                                 │
     │                                                       │
     │ 9. Update UI in real-time                            │
     │    - Add transaction to list                         │
     │    - Update revenue chart                            │
     │    - Update summary totals                           │
     │    - Show notification                               │
     │                                                       │
```

### Socket.io Room Structure

```
County Rooms (Isolated by county_id):
├── county_1  (Mombasa)
│   ├── User 1 (CFO)
│   ├── User 2 (Supervisor)
│   └── User 3 (Officer)
├── county_47 (Nairobi)
│   ├── User 789 (CFO)
│   ├── User 123 (Officer)
│   └── User 456 (Supervisor)
└── county_30 (Baringo)
    └── User 999 (CFO)

Events per room:
- new_transaction
- transaction_updated
- payment_completed
- officer_online
- officer_offline
```

---

## M-Pesa Payment Flow

### STK Push Flow

```
┌──────────┐         ┌──────────┐         ┌──────────┐         ┌──────────┐
│  Officer │         │  Backend │         │  M-Pesa  │         │  User    │
│   App    │         │  Server  │         │  Daraja  │         │  Phone   │
└────┬─────┘         └────┬─────┘         └────┬─────┘         └────┬─────┘
     │                     │                     │                     │
     │ 1. Initiate M-Pesa payment                │                     │
     │    - Amount: 5000                         │                     │
     │    - Phone: 254712345678                  │                     │
     │                     │                     │                     │
     │ 2. POST /api/mpesa/stk-push               │                     │
     ├────────────────────>│                     │                     │
     │                     │                     │                     │
     │                     │ 3. Get OAuth token  │                     │
     │                     ├────────────────────>│                     │
     │                     │<────────────────────┤                     │
     │                     │                     │                     │
     │                     │ 4. Initiate STK Push│                     │
     │                     │    POST /mpesa/stkpush/v1/processrequest │
     │                     ├────────────────────>│                     │
     │                     │                     │                     │
     │                     │                     │ 5. Send STK prompt  │
     │                     │                     ├────────────────────>│
     │                     │                     │                     │
     │                     │ 6. Return CheckoutRequestID               │
     │                     │<────────────────────┤                     │
     │                     │                     │                     │
     │ 7. Return pending status                  │                     │
     │<────────────────────┤                     │                     │
     │    {                │                     │                     │
     │      status: "pending",                   │                     │
     │      checkout_request_id: "ws_CO_..."    │                     │
     │    }                │                     │                     │
     │                     │                     │                     │
     │ 8. Show "Waiting for payment..."          │                     │
     │                     │                     │                     │
     │                     │                     │ 9. User enters PIN  │
     │                     │                     │<────────────────────┤
     │                     │                     │                     │
     │                     │                     │ 10. Payment processed
     │                     │                     │                     │
     │                     │ 11. Callback        │                     │
     │                     │<────────────────────┤                     │
     │                     │    POST /api/mpesa/callback               │
     │                     │    {                │                     │
     │                     │      ResultCode: 0, │                     │
     │                     │      CheckoutRequestID: "ws_CO_...",     │
     │                     │      MpesaReceiptNumber: "OEI2AK4Q16"    │
     │                     │    }                │                     │
     │                     │                     │                     │
     │                     │ 12. Update transaction                    │
     │                     │     - Status: completed                   │
     │                     │     - Payment ref: OEI2AK4Q16             │
     │                     │                     │                     │
     │                     │ 13. Emit Socket.io event                  │
     │                     │     - payment_completed                   │
     │                     │                     │                     │
     │ 14. Receive real-time update              │                     │
     │<────────────────────┤                     │                     │
     │                     │                     │                     │
     │ 15. Show success    │                     │                     │
     │     - Payment confirmed                   │                     │
     │     - Generate receipt                    │                     │
     │                     │                     │                     │
```

---

## Dashboard Data Flow

### Revenue Summary Flow

```
┌──────────┐                                           ┌──────────┐
│  CFO     │                                           │  Backend │
│Dashboard │                                           │  Server  │
└────┬─────┘                                           └────┬─────┘
     │                                                       │
     │ 1. GET /api/dashboard/summary                        │
     │    Authorization: Bearer <accessToken>               │
     │    Query: ?period=today                              │
     ├──────────────────────────────────────────────────────>│
     │                                                       │
     │                                   2. Extract county_id: 47
     │                                      from JWT         │
     │                                                       │
     │                                   3. Query database  │
     │                                      SELECT           │
     │                                        COUNT(*) as total_transactions,
     │                                        SUM(amount) as total_revenue,
     │                                        COUNT(DISTINCT officer_id) as active_officers
     │                                      FROM transactions
     │                                      WHERE county_id = 47
     │                                        AND DATE(created_at) = CURRENT_DATE
     │                                        AND status = 'completed'
     │                                                       │
     │                                   4. Query by ward   │
     │                                      SELECT ward_id, SUM(amount)
     │                                      FROM transactions
     │                                      WHERE county_id = 47
     │                                        AND DATE(created_at) = CURRENT_DATE
     │                                      GROUP BY ward_id
     │                                                       │
     │ 5. Return summary data                               │
     │<──────────────────────────────────────────────────────┤
     │    {                                                  │
     │      total_revenue: 1250000,                         │
     │      total_transactions: 250,                        │
     │      active_officers: 15,                            │
     │      by_ward: [                                      │
     │        { ward_id: 1, revenue: 300000 },             │
     │        { ward_id: 2, revenue: 450000 },             │
     │        ...                                           │
     │      ],                                              │
     │      by_service: [...],                             │
     │      by_payment_method: {...}                       │
     │    }                                                  │
     │                                                       │
     │ 6. Render dashboard                                  │
     │    - Display charts                                  │
     │    - Show KPIs                                       │
     │    - Render tables                                   │
     │                                                       │
```

---

## Error Handling Flow

### Network Error Handling

```
┌──────────┐
│  Flutter │
│   App    │
└────┬─────┘
     │
     │ 1. API request fails
     │    - Network timeout
     │    - Connection refused
     │    - DNS error
     │
     │ 2. Dio interceptor catches error
     │    - Check error type
     │    - Determine if retryable
     │
     │ 3. Retry logic (if applicable)
     │    - Retry count: 0/3
     │    - Exponential backoff
     │    - Wait: 1s, 2s, 4s
     │
     │ 4. If all retries fail
     │    - Save to sync queue
     │    - Show offline indicator
     │    - Continue with local data
     │
     │ 5. User notification
     │    - "Working offline"
     │    - "Changes will sync when online"
     │
```

### Validation Error Handling

```
┌──────────┐                                           ┌──────────┐
│  Flutter │                                           │  Backend │
│   App    │                                           │  Server  │
└────┬─────┘                                           └────┬─────┘
     │                                                       │
     │ 1. POST /api/transactions                            │
     │    { invalid data }                                  │
     ├──────────────────────────────────────────────────────>│
     │                                                       │
     │                                   2. Validation fails│
     │                                      - Missing required fields
     │                                      - Invalid format │
     │                                      - Business rule violation
     │                                                       │
     │ 3. 400 Bad Request                                   │
     │<──────────────────────────────────────────────────────┤
     │    {                                                  │
     │      error: "Validation failed",                     │
     │      details: [                                      │
     │        { field: "amount", message: "Must be > 0" }, │
     │        { field: "phone", message: "Invalid format" }│
     │      ]                                                │
     │    }                                                  │
     │                                                       │
     │ 4. Display validation errors                         │
     │    - Highlight invalid fields                        │
     │    - Show error messages                             │
     │    - Allow user to correct                           │
     │                                                       │
```

---

## Performance Considerations

### Data Flow Optimizations

1. **Pagination**: Large lists paginated (50 items per page)
2. **Caching**: Frequently accessed data cached locally
3. **Lazy Loading**: Load data on demand
4. **Batch Operations**: Group multiple operations
5. **Compression**: Gzip compression for API responses
6. **Connection Pooling**: Reuse database connections
7. **Indexing**: Database indexes on frequently queried columns

### Network Optimization

1. **Request Debouncing**: Prevent duplicate requests
2. **Request Cancellation**: Cancel outdated requests
3. **Retry Strategy**: Exponential backoff for failed requests
4. **Timeout Configuration**: Appropriate timeouts per endpoint
5. **Offline Queue**: Batch sync when online

---

## Related Documentation

- [System Architecture](./README.md)
- [Offline Sync Design](./offline_sync_design.md)
- [County Isolation Design](./county_isolation_design.md)

---

**Last Updated**: June 2026  
**Version**: 1.0.0