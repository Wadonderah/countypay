# County Isolation Strategy

## Overview

The County Revenue Collection System implements a **multi-tenant architecture** where each of Kenya's 47 counties operates as an isolated tenant on a single shared infrastructure. This document explains the isolation strategy that ensures data security and prevents cross-county data access.

## Core Principles

1. **Single Database, Logical Isolation**: All counties share one PostgreSQL database, but data is logically separated using `county_id` columns
2. **JWT-Based Identification**: Every authenticated user's JWT token contains their `county_id`
3. **Middleware Enforcement**: County isolation is enforced at the middleware layer before any database query
4. **Query-Level Filtering**: All database queries automatically include `WHERE county_id = $1` clauses

## Architecture Layers

### 1. Authentication Layer (JWT)

When a user logs in, their JWT token includes:
```javascript
{
  userId: 123,
  email: "officer@nairobi.go.ke",
  role: "officer",
  countyId: 1,  // Nairobi County
  wardId: 45
}
```

### 2. Middleware Layer

#### a. Authentication Middleware (`middleware/auth.js`)
- Verifies JWT token validity
- Extracts user information including `county_id`
- Attaches user data to `req.user`

#### b. County Isolation Middleware (`middleware/countyIsolation.js`)
- Extracts `county_id` from authenticated user
- Attaches `county_id` to `req.countyId` for easy access
- Validates county_id in request body/params matches user's county
- Adds county filter to query operations

#### c. Role Guard Middleware (`middleware/roleGuard.js`)
- Enforces role-based access control
- Officers can only access their assigned ward
- Supervisors can access all wards in their county
- CFOs have full county access

### 3. Model Layer

All models implement county isolation in their queries:

```javascript
// Example: Get transactions for a county
const getTransactionsByCounty = async (countyId, filters = {}) => {
  const result = await query(
    `SELECT * FROM transactions 
     WHERE county_id = $1  -- County isolation
     ORDER BY created_at DESC`,
    [countyId]
  );
  return result.rows;
};
```

### 4. Controller Layer

Controllers receive `req.countyId` from middleware and pass it to models:

```javascript
const getTransactions = asyncHandler(async (req, res) => {
  const countyId = req.countyId;  // From middleware
  const transactions = await TransactionModel.getTransactionsByCounty(countyId);
  res.json({ success: true, data: { transactions } });
});
```

## Database Schema

Every multi-tenant table includes a `county_id` column:

```sql
CREATE TABLE transactions (
  id SERIAL PRIMARY KEY,
  county_id INTEGER NOT NULL REFERENCES counties(id),
  ward_id INTEGER REFERENCES wards(id),
  officer_id INTEGER REFERENCES users(id),
  -- ... other columns
  CONSTRAINT fk_county FOREIGN KEY (county_id) REFERENCES counties(id)
);

-- Index for performance
CREATE INDEX idx_transactions_county_id ON transactions(county_id);
```

## Security Measures

### 1. Middleware Chain
Every protected route uses this middleware chain:
```javascript
router.use(authenticate);           // Verify JWT
router.use(enforceCountyIsolation); // Extract & validate county_id
router.use(requireRole(['officer', 'supervisor', 'cfo'])); // Check role
```

### 2. Query Validation
- All queries include `county_id` in WHERE clause
- Foreign key constraints prevent cross-county references
- Database indexes on `county_id` ensure query performance

### 3. Request Validation
- Body validation: Ensures `county_id` in request matches user's county
- Param validation: Validates URL parameters don't reference other counties
- Query validation: Filters are scoped to user's county

### 4. Real-time Isolation
Socket.io rooms are county-specific:
```javascript
// Users join county-specific rooms
socket.join(`county_${countyId}`);

// Emit only to specific county
io.to(`county_${countyId}`).emit('transaction:created', data);
```

## Usage Examples

### Creating a Transaction
```javascript
// 1. User authenticates (JWT contains county_id: 1)
// 2. Middleware extracts county_id and attaches to req.countyId
// 3. Controller creates transaction with county_id

const createTransaction = async (req, res) => {
  const countyId = req.countyId; // From middleware (e.g., 1 for Nairobi)
  
  const transaction = await TransactionModel.createTransaction({
    countyId,  // Automatically set from authenticated user
    wardId: req.user.wardId,
    officerId: req.user.userId,
    // ... other fields
  });
  
  // Transaction is created with county_id = 1
  // Only users from Nairobi County can see it
};
```

### Querying Transactions
```javascript
// User from Nairobi (county_id: 1) queries transactions
// Middleware ensures they only see Nairobi transactions

const getTransactions = async (req, res) => {
  const countyId = req.countyId; // 1 (Nairobi)
  
  // This query will ONLY return transactions where county_id = 1
  const transactions = await TransactionModel.getTransactionsByCounty(countyId);
  
  // User from Mombasa (county_id: 2) would get different results
};
```

## Testing County Isolation

### Unit Tests
```javascript
describe('County Isolation', () => {
  it('should only return transactions for user county', async () => {
    const nairobiUser = { countyId: 1 };
    const mombasaUser = { countyId: 2 };
    
    const nairobiTxns = await getTransactions(nairobiUser.countyId);
    const mombasaTxns = await getTransactions(mombasaUser.countyId);
    
    // Verify no overlap
    expect(nairobiTxns).not.toContain(mombasaTxns);
  });
});
```

### Integration Tests
- Test cross-county access attempts (should fail)
- Test JWT token manipulation (should fail)
- Test direct database queries (should include county_id)

## Performance Considerations

1. **Indexes**: All `county_id` columns are indexed
2. **Query Planning**: PostgreSQL query planner optimizes county-filtered queries
3. **Connection Pooling**: Shared pool across all counties
4. **Caching**: County-specific cache keys (e.g., `county_1_transactions`)

## Monitoring & Auditing

### Logging
All county access is logged:
```javascript
logger.info('County access:', {
  userId: req.user.userId,
  countyId: req.countyId,
  action: 'GET /api/transactions',
  timestamp: new Date().toISOString()
});
```

### Audit Trail
- All queries log county_id
- Failed access attempts are logged
- Cross-county access attempts trigger alerts

## Best Practices

1. **Always use middleware**: Never bypass authentication/isolation middleware
2. **Never trust client input**: Always use `req.countyId` from middleware, not request body
3. **Test isolation**: Write tests for every model to verify county isolation
4. **Index county_id**: Ensure all multi-tenant tables have indexed `county_id`
5. **Validate foreign keys**: Ensure referenced records belong to same county

## Common Pitfalls

❌ **DON'T**: Trust county_id from request body
```javascript
const countyId = req.body.county_id; // WRONG!
```

✅ **DO**: Use county_id from middleware
```javascript
const countyId = req.countyId; // CORRECT!
```

❌ **DON'T**: Skip county filtering in queries
```javascript
SELECT * FROM transactions; // WRONG! No county filter
```

✅ **DO**: Always filter by county_id
```javascript
SELECT * FROM transactions WHERE county_id = $1; // CORRECT!
```

## Future Enhancements

1. **Row-Level Security (RLS)**: Implement PostgreSQL RLS for additional database-level isolation
2. **Separate Schemas**: Consider separate database schemas per county for larger deployments
3. **Read Replicas**: County-specific read replicas for high-traffic counties
4. **Data Residency**: Option to store specific counties in specific regions

## Conclusion

The county isolation strategy ensures that:
- ✅ Each county's data is completely isolated
- ✅ Users can only access their county's data
- ✅ Cross-county data leaks are prevented
- ✅ Performance is maintained through proper indexing
- ✅ System scales to support all 47 counties on shared infrastructure

This approach provides strong multi-tenancy while maintaining simplicity and performance.