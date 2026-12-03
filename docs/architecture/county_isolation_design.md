# County Isolation Design

## Table of Contents
1. [Overview](#overview)
2. [Multi-Tenant Architecture](#multi-tenant-architecture)
3. [JWT Token Structure](#jwt-token-structure)
4. [Authentication Flow](#authentication-flow)
5. [County Isolation Middleware](#county-isolation-middleware)
6. [Database Query Filtering](#database-query-filtering)
7. [API Endpoint Security](#api-endpoint-security)
8. [Real-Time Isolation](#real-time-isolation)
9. [Security Considerations](#security-considerations)
10. [Testing Strategy](#testing-strategy)

---

## Overview

The County Revenue Collection System serves all 47 Kenyan counties from a single server deployment. **County isolation** ensures that each county's data is completely separated and inaccessible to other counties, despite sharing the same database and application server.

### Key Principles

1. **Zero Trust**: Never trust client-provided county_id
2. **JWT-Based**: County ID embedded in JWT token
3. **Middleware Enforcement**: Every request validates county_id
4. **Query-Level Filtering**: All database queries filter by county_id
5. **No Cross-County Access**: Users can only access their county's data
6. **Audit Trail**: Log all access attempts for security monitoring

---

## Multi-Tenant Architecture

### Isolation Strategy

```
┌─────────────────────────────────────────────────────────────┐
│                    Single Server Deployment                  │
│                                                              │
│  ┌────────────────────────────────────────────────────┐    │
│  │              Application Server                     │    │
│  │  - Single Node.js instance                         │    │
│  │  - Shared codebase                                 │    │
│  │  - County isolation via middleware                 │    │
│  └────────────────────────────────────────────────────┘    │
│                            ↓                                 │
│  ┌────────────────────────────────────────────────────┐    │
│  │              PostgreSQL Database                    │    │
│  │  - Single database instance                        │    │
│  │  - All tables include county_id column            │    │
│  │  - Row-level isolation                             │    │
│  └────────────────────────────────────────────────────┘    │
│                                                              │
│  County Data Isolation:                                     │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐    │
│  │  County 1    │  │  County 2    │  │  County 47   │    │
│  │  (Mombasa)   │  │  (Nairobi)   │  │  (Nairobi)   │    │
│  │              │  │              │  │              │    │
│  │  Users: 50   │  │  Users: 200  │  │  Users: 150  │    │
│  │  Trans: 1000 │  │  Trans: 5000 │  │  Trans: 3000 │    │
│  └──────────────┘  └──────────────┘  └──────────────┘    │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

### Why Single Database?

**Advantages**:
- Simplified deployment and maintenance
- Lower infrastructure costs
- Easier backup and disaster recovery
- Centralized monitoring and logging
- Simplified schema migrations

**Security Measures**:
- JWT-based county identification
- Middleware enforcement on every request
- Query-level filtering with parameterized queries
- Audit logging for all data access
- Regular security audits

---

## JWT Token Structure

### Token Payload

```javascript
// JWT Payload Structure
{
  // Standard claims
  "iat": 1686410000,           // Issued at (Unix timestamp)
  "exp": 1686410900,           // Expires at (15 minutes later)
  "iss": "countypay-api",      // Issuer
  
  // Custom claims
  "user_id": 123,              // User's database ID
  "county_id": 47,             // ⭐ County ID (CRITICAL)
  "ward_id": 5,                // Ward ID (optional, for officers)
  "role": "officer",           // User role (officer/supervisor/cfo)
  "email": "officer@nairobi.ke",
  "name": "John Doe"
}
```

### Token Generation

```javascript
// backend/src/config/jwt.js
const jwt = require('jsonwebtoken');

function generateAccessToken(user) {
  const payload = {
    user_id: user.id,
    county_id: user.county_id,  // ⭐ From user's database record
    ward_id: user.ward_id,
    role: user.role,
    email: user.email,
    name: user.name,
  };
  
  return jwt.sign(payload, process.env.JWT_SECRET, {
    expiresIn: process.env.JWT_EXPIRES_IN || '15m',
    issuer: 'countypay-api',
  });
}

function generateRefreshToken(user) {
  const payload = {
    user_id: user.id,
    county_id: user.county_id,
    type: 'refresh',
  };
  
  return jwt.sign(payload, process.env.JWT_SECRET, {
    expiresIn: process.env.REFRESH_TOKEN_EXPIRES_IN || '7d',
    issuer: 'countypay-api',
  });
}

module.exports = {
  generateAccessToken,
  generateRefreshToken,
};
```

### Token Verification

```javascript
// backend/src/config/jwt.js
function verifyToken(token) {
  try {
    const decoded = jwt.verify(token, process.env.JWT_SECRET, {
      issuer: 'countypay-api',
    });
    
    // Validate required claims
    if (!decoded.user_id || !decoded.county_id) {
      throw new Error('Invalid token: missing required claims');
    }
    
    return decoded;
  } catch (error) {
    if (error.name === 'TokenExpiredError') {
      throw new Error('Token expired');
    }
    if (error.name === 'JsonWebTokenError') {
      throw new Error('Invalid token');
    }
    throw error;
  }
}

module.exports = {
  generateAccessToken,
  generateRefreshToken,
  verifyToken,
};
```

---

## Authentication Flow

### Login with County Isolation

```
┌──────────┐                                           ┌──────────┐
│  Client  │                                           │  Server  │
└────┬─────┘                                           └────┬─────┘
     │                                                       │
     │ 1. POST /api/auth/login                              │
     │    { email: "officer@nairobi.ke", password: "***" } │
     ├──────────────────────────────────────────────────────>│
     │                                                       │
     │                                   2. Query database  │
     │                                      SELECT id, email, password_hash,
     │                                             county_id, ward_id, role
     │                                      FROM users
     │                                      WHERE email = $1
     │                                                       │
     │                                   3. Verify password │
     │                                      bcrypt.compare(password, hash)
     │                                                       │
     │                                   4. Generate JWT    │
     │                                      - Include county_id: 47
     │                                      - Include user_id: 123
     │                                      - Include role: "officer"
     │                                      - Include ward_id: 5
     │                                                       │
     │ 5. Return tokens                                     │
     │<──────────────────────────────────────────────────────┤
     │    {                                                  │
     │      accessToken: "eyJhbGc...",                      │
     │      refreshToken: "dGhpc2lz...",                    │
     │      user: {                                         │
     │        id: 123,                                      │
     │        county_id: 47,  ⭐ County ID in response     │
     │        role: "officer"                               │
     │      }                                                │
     │    }                                                  │
     │                                                       │
     │ 6. Store tokens securely                             │
     │    - flutter_secure_storage                          │
     │                                                       │
```

---

## County Isolation Middleware

### Authentication Middleware

```javascript
// backend/src/middleware/auth.js
const { verifyToken } = require('../config/jwt');

async function authMiddleware(req, res, next) {
  try {
    // 1. Extract token from Authorization header
    const authHeader = req.headers.authorization;
    
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return res.status(401).json({
        error: 'Unauthorized',
        message: 'No token provided',
      });
    }
    
    const token = authHeader.substring(7); // Remove "Bearer "
    
    // 2. Verify and decode token
    const decoded = verifyToken(token);
    
    // 3. Attach user info to request
    req.user = {
      id: decoded.user_id,
      county_id: decoded.county_id,  // ⭐ County ID from JWT
      ward_id: decoded.ward_id,
      role: decoded.role,
      email: decoded.email,
    };
    
    // 4. Log access for audit
    req.log.info({
      user_id: req.user.id,
      county_id: req.user.county_id,
      endpoint: req.path,
      method: req.method,
    }, 'API access');
    
    next();
  } catch (error) {
    return res.status(401).json({
      error: 'Unauthorized',
      message: error.message,
    });
  }
}

module.exports = authMiddleware;
```

### County Isolation Middleware

```javascript
// backend/src/middleware/countyIsolation.js

/**
 * County Isolation Middleware
 * 
 * Ensures all requests are scoped to the user's county.
 * Prevents cross-county data access.
 */
function countyIsolationMiddleware(req, res, next) {
  // 1. Verify county_id exists (set by auth middleware)
  if (!req.user || !req.user.county_id) {
    return res.status(403).json({
      error: 'Forbidden',
      message: 'County ID not found in token',
    });
  }
  
  // 2. Attach county_id to request for easy access
  req.countyId = req.user.county_id;
  
  // 3. If request body contains county_id, validate it matches JWT
  if (req.body && req.body.county_id) {
    if (req.body.county_id !== req.countyId) {
      req.log.warn({
        user_id: req.user.id,
        jwt_county_id: req.countyId,
        body_county_id: req.body.county_id,
      }, 'County ID mismatch attempt');
      
      return res.status(403).json({
        error: 'Forbidden',
        message: 'County ID mismatch',
      });
    }
  }
  
  // 4. If query params contain county_id, validate it
  if (req.query && req.query.county_id) {
    if (parseInt(req.query.county_id) !== req.countyId) {
      return res.status(403).json({
        error: 'Forbidden',
        message: 'Cannot access other county data',
      });
    }
  }
  
  // 5. If URL params contain county_id, validate it
  if (req.params && req.params.county_id) {
    if (parseInt(req.params.county_id) !== req.countyId) {
      return res.status(403).json({
        error: 'Forbidden',
        message: 'Cannot access other county data',
      });
    }
  }
  
  next();
}

module.exports = countyIsolationMiddleware;
```

### Middleware Chain

```javascript
// backend/src/app.js
const express = require('express');
const authMiddleware = require('./middleware/auth');
const countyIsolationMiddleware = require('./middleware/countyIsolation');

const app = express();

// Public routes (no authentication)
app.use('/api/auth', authRoutes);
app.use('/api/health', healthRoutes);

// Protected routes (require authentication + county isolation)
app.use('/api/transactions', 
  authMiddleware,              // 1. Verify JWT
  countyIsolationMiddleware,   // 2. Enforce county isolation
  transactionRoutes            // 3. Handle request
);

app.use('/api/dashboard',
  authMiddleware,
  countyIsolationMiddleware,
  dashboardRoutes
);

// ... other protected routes
```

---

## Database Query Filtering

### Model-Level Filtering

```javascript
// backend/src/models/Transaction.js
const db = require('../config/db');

class Transaction {
  /**
   * Get all transactions for a county
   * ⭐ Always filter by county_id
   */
  static async findByCounty(countyId, options = {}) {
    const { limit = 50, offset = 0, status } = options;
    
    let query = `
      SELECT t.*, u.name as officer_name, w.name as ward_name
      FROM transactions t
      JOIN users u ON t.officer_id = u.id
      JOIN wards w ON t.ward_id = w.id
      WHERE t.county_id = $1  -- ⭐ County filter
    `;
    
    const params = [countyId];
    let paramIndex = 2;
    
    if (status) {
      query += ` AND t.status = $${paramIndex}`;
      params.push(status);
      paramIndex++;
    }
    
    query += ` ORDER BY t.created_at DESC LIMIT $${paramIndex} OFFSET $${paramIndex + 1}`;
    params.push(limit, offset);
    
    const result = await db.query(query, params);
    return result.rows;
  }
  
  /**
   * Get transaction by ID
   * ⭐ Must belong to the county
   */
  static async findById(id, countyId) {
    const query = `
      SELECT t.*, u.name as officer_name, w.name as ward_name
      FROM transactions t
      JOIN users u ON t.officer_id = u.id
      JOIN wards w ON t.ward_id = w.id
      WHERE t.id = $1 AND t.county_id = $2  -- ⭐ Both ID and county
    `;
    
    const result = await db.query(query, [id, countyId]);
    
    if (result.rows.length === 0) {
      return null; // Not found or wrong county
    }
    
    return result.rows[0];
  }
  
  /**
   * Create transaction
   * ⭐ Force county_id from JWT
   */
  static async create(data, countyId) {
    const query = `
      INSERT INTO transactions (
        county_id,  -- ⭐ From JWT, not from client
        officer_id,
        ward_id,
        service_id,
        amount,
        payment_method,
        payer_name,
        payer_phone,
        transaction_ref,
        status
      ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
      RETURNING *
    `;
    
    const values = [
      countyId,  // ⭐ From JWT
      data.officer_id,
      data.ward_id,
      data.service_id,
      data.amount,
      data.payment_method,
      data.payer_name,
      data.payer_phone,
      data.transaction_ref,
      data.status || 'pending',
    ];
    
    const result = await db.query(query, values);
    return result.rows[0];
  }
  
  /**
   * Update transaction
   * ⭐ Must belong to the county
   */
  static async update(id, data, countyId) {
    const query = `
      UPDATE transactions
      SET 
        status = COALESCE($1, status),
        payment_ref = COALESCE($2, payment_ref),
        updated_at = NOW()
      WHERE id = $3 AND county_id = $4  -- ⭐ Both ID and county
      RETURNING *
    `;
    
    const result = await db.query(query, [
      data.status,
      data.payment_ref,
      id,
      countyId,  // ⭐ From JWT
    ]);
    
    if (result.rows.length === 0) {
      return null; // Not found or wrong county
    }
    
    return result.rows[0];
  }
  
  /**
   * Delete transaction
   * ⭐ Must belong to the county
   */
  static async delete(id, countyId) {
    const query = `
      DELETE FROM transactions
      WHERE id = $1 AND county_id = $2  -- ⭐ Both ID and county
      RETURNING id
    `;
    
    const result = await db.query(query, [id, countyId]);
    return result.rows.length > 0;
  }
}

module.exports = Transaction;
```

### Controller-Level Enforcement

```javascript
// backend/src/controllers/transactionController.js
const Transaction = require('../models/Transaction');

class TransactionController {
  /**
   * Get all transactions
   * Uses county_id from JWT (req.countyId)
   */
  static async list(req, res) {
    try {
      const countyId = req.countyId;  // ⭐ From middleware
      const { limit, offset, status } = req.query;
      
      const transactions = await Transaction.findByCounty(countyId, {
        limit: parseInt(limit) || 50,
        offset: parseInt(offset) || 0,
        status,
      });
      
      res.json({
        data: transactions,
        county_id: countyId,  // Include for client verification
      });
    } catch (error) {
      req.log.error(error, 'Error fetching transactions');
      res.status(500).json({
        error: 'Internal Server Error',
        message: 'Failed to fetch transactions',
      });
    }
  }
  
  /**
   * Get transaction by ID
   * Validates county ownership
   */
  static async getById(req, res) {
    try {
      const { id } = req.params;
      const countyId = req.countyId;  // ⭐ From middleware
      
      const transaction = await Transaction.findById(id, countyId);
      
      if (!transaction) {
        return res.status(404).json({
          error: 'Not Found',
          message: 'Transaction not found or access denied',
        });
      }
      
      res.json({ data: transaction });
    } catch (error) {
      req.log.error(error, 'Error fetching transaction');
      res.status(500).json({
        error: 'Internal Server Error',
        message: 'Failed to fetch transaction',
      });
    }
  }
  
  /**
   * Create transaction
   * Forces county_id from JWT
   */
  static async create(req, res) {
    try {
      const countyId = req.countyId;  // ⭐ From middleware
      const userId = req.user.id;
      
      // Validate ward belongs to county
      const ward = await Ward.findById(req.body.ward_id, countyId);
      if (!ward) {
        return res.status(400).json({
          error: 'Bad Request',
          message: 'Invalid ward for this county',
        });
      }
      
      // Create transaction with county_id from JWT
      const transaction = await Transaction.create({
        ...req.body,
        officer_id: userId,
      }, countyId);  // ⭐ Force county_id
      
      // Emit real-time event to county room
      req.io.to(`county_${countyId}`).emit('new_transaction', transaction);
      
      res.status(201).json({ data: transaction });
    } catch (error) {
      req.log.error(error, 'Error creating transaction');
      res.status(500).json({
        error: 'Internal Server Error',
        message: 'Failed to create transaction',
      });
    }
  }
}

module.exports = TransactionController;
```

---

## API Endpoint Security

### Route Protection Pattern

```javascript
// backend/src/routes/transactions.js
const express = require('express');
const router = express.Router();
const TransactionController = require('../controllers/transactionController');
const authMiddleware = require('../middleware/auth');
const countyIsolationMiddleware = require('../middleware/countyIsolation');
const roleGuard = require('../middleware/roleGuard');

// All routes require authentication + county isolation
router.use(authMiddleware);
router.use(countyIsolationMiddleware);

// GET /api/transactions - List transactions (all roles)
router.get('/', TransactionController.list);

// GET /api/transactions/:id - Get transaction (all roles)
router.get('/:id', TransactionController.getById);

// POST /api/transactions - Create transaction (officer, supervisor)
router.post('/', 
  roleGuard(['officer', 'supervisor']),
  TransactionController.create
);

// PUT /api/transactions/:id - Update transaction (supervisor, cfo)
router.put('/:id',
  roleGuard(['supervisor', 'cfo']),
  TransactionController.update
);

// DELETE /api/transactions/:id - Delete transaction (cfo only)
router.delete('/:id',
  roleGuard(['cfo']),
  TransactionController.delete
);

module.exports = router;
```

### Role-Based Access Control

```javascript
// backend/src/middleware/roleGuard.js

/**
 * Role Guard Middleware
 * Restricts access based on user role
 */
function roleGuard(allowedRoles) {
  return (req, res, next) => {
    if (!req.user || !req.user.role) {
      return res.status(403).json({
        error: 'Forbidden',
        message: 'User role not found',
      });
    }
    
    if (!allowedRoles.includes(req.user.role)) {
      req.log.warn({
        user_id: req.user.id,
        user_role: req.user.role,
        required_roles: allowedRoles,
        endpoint: req.path,
      }, 'Unauthorized role access attempt');
      
      return res.status(403).json({
        error: 'Forbidden',
        message: 'Insufficient permissions',
      });
    }
    
    next();
  };
}

module.exports = roleGuard;
```

---

## Real-Time Isolation

### Socket.io County Rooms

```javascript
// backend/src/realtime/index.js
const { verifyToken } = require('../config/jwt');

function setupSocketIO(io) {
  // Authentication middleware for Socket.io
  io.use((socket, next) => {
    try {
      const token = socket.handshake.auth.token;
      
      if (!token) {
        return next(new Error('Authentication error'));
      }
      
      const decoded = verifyToken(token);
      
      // Attach user info to socket
      socket.user = {
        id: decoded.user_id,
        county_id: decoded.county_id,  // ⭐ County ID
        role: decoded.role,
      };
      
      next();
    } catch (error) {
      next(new Error('Authentication error'));
    }
  });
  
  io.on('connection', (socket) => {
    const countyId = socket.user.county_id;
    const roomName = `county_${countyId}`;
    
    // Join county-specific room
    socket.join(roomName);
    
    console.log(`User ${socket.user.id} joined room ${roomName}`);
    
    // Emit only to county room
    socket.on('transaction_created', (data) => {
      io.to(roomName).emit('new_transaction', data);
    });
    
    socket.on('disconnect', () => {
      console.log(`User ${socket.user.id} left room ${roomName}`);
    });
  });
}

module.exports = setupSocketIO;
```

### Emitting County-Scoped Events

```javascript
// In controller or service
function emitTransactionEvent(io, countyId, event, data) {
  const roomName = `county_${countyId}`;
  io.to(roomName).emit(event, data);
}

// Usage
emitTransactionEvent(req.io, req.countyId, 'new_transaction', transaction);
```

---

## Security Considerations

### Security Checklist

```
✅ JWT contains county_id (not client-provided)
✅ All API routes protected by auth middleware
✅ County isolation middleware on all protected routes
✅ All database queries filter by county_id
✅ No cross-county data access possible
✅ Socket.io rooms scoped by county
✅ Audit logging for all access attempts
✅ Role-based access control implemented
✅ Input validation on all endpoints
✅ Parameterized queries prevent SQL injection
✅ Rate limiting to prevent abuse
✅ HTTPS/TLS encryption in production
```

### Attack Scenarios & Mitigations

```
┌─────────────────────────────────────────────────────────────┐
│                    Attack Scenarios                          │
└─────────────────────────────────────────────────────────────┘

1. Token Manipulation
   Attack: User modifies JWT to change county_id
   Mitigation: JWT signature verification fails
   
2. County ID in Request Body
   Attack: User sends different county_id in request
   Mitigation: Middleware validates against JWT county_id
   
3. Direct Database Access
   Attack: Attacker gains database access
   Mitigation: All queries filter by county_id, audit logs
   
4. Cross-County API Calls
   Attack: User tries to access other county's data
   Mitigation: Middleware blocks, audit log created
   
5. Socket.io Room Hopping
   Attack: User tries to join other county's room
   Mitigation: Room name derived from JWT county_id
   
6. SQL Injection
   Attack: Malicious input in queries
   Mitigation: Parameterized queries, input validation
```

### Audit Logging

```javascript
// backend/src/middleware/auditLog.js
const db = require('../config/db');

async function auditLogMiddleware(req, res, next) {
  // Log after response is sent
  res.on('finish', async () => {
    try {
      await db.query(`
        INSERT INTO audit_logs (
          user_id,
          county_id,
          action,
          resource,
          resource_id,
          method,
          path,
          status_code,
          ip_address,
          user_agent
        ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
      `, [
        req.user?.id,
        req.user?.county_id,
        req.method,
        req.baseUrl,
        req.params.id,
        req.method,
        req.path,
        res.statusCode,
        req.ip,
        req.get('user-agent'),
      ]);
    } catch (error) {
      console.error('Audit log error:', error);
    }
  });
  
  next();
}

module.exports = auditLogMiddleware;
```

---

## Testing Strategy

### Unit Tests

```javascript
// backend/test/unit/countyIsolation.test.js
const { expect } = require('chai');
const countyIsolationMiddleware = require('../../src/middleware/countyIsolation');

describe('County Isolation Middleware', () => {
  it('should allow request with matching county_id', () => {
    const req = {
      user: { county_id: 47 },
      body: { county_id: 47 },
    };
    const res = {};
    const next = sinon.spy();
    
    countyIsolationMiddleware(req, res, next);
    
    expect(next.calledOnce).to.be.true;
    expect(req.countyId).to.equal(47);
  });
  
  it('should block request with mismatched county_id', () => {
    const req = {
      user: { county_id: 47 },
      body: { county_id: 1 },  // Different county
    };
    const res = {
      status: sinon.stub().returnsThis(),
      json: sinon.spy(),
    };
    const next = sinon.spy();
    
    countyIsolationMiddleware(req, res, next);
    
    expect(next.called).to.be.false;
    expect(res.status.calledWith(403)).to.be.true;
  });
});
```

### Integration Tests

```javascript
// backend/test/integration/transactions.test.js
const request = require('supertest');
const app = require('../../src/app');

describe('Transaction API - County Isolation', () => {
  let county1Token, county2Token;
  
  before(async () => {
    // Login as County 1 user
    const res1 = await request(app)
      .post('/api/auth/login')
      .send({ email: 'officer@mombasa.ke', password: 'password' });
    county1Token = res1.body.accessToken;
    
    // Login as County 2 user
    const res2 = await request(app)
      .post('/api/auth/login')
      .send({ email: 'officer@nairobi.ke', password: 'password' });
    county2Token = res2.body.accessToken;
  });
  
  it('should only return transactions for user\'s county', async () => {
    const res = await request(app)
      .get('/api/transactions')
      .set('Authorization', `Bearer ${county1Token}`);
    
    expect(res.status).to.equal(200);
    expect(res.body.data).to.be.an('array');
    
    // All transactions should belong to county 1
    res.body.data.forEach(txn => {
      expect(txn.county_id).to.equal(1);
    });
  });
  
  it('should not allow access to other county\'s transaction', async () => {
    // Create transaction in county 1
    const createRes = await request(app)
      .post('/api/transactions')
      .set('Authorization', `Bearer ${county1Token}`)
      .send({ /* transaction data */ });
    
    const transactionId = createRes.body.data.id;
    
    // Try to access with county 2 token
    const accessRes = await request(app)
      .get(`/api/transactions/${transactionId}`)
      .set('Authorization', `Bearer ${county2Token}`);
    
    expect(accessRes.status).to.equal(404); // Not found (hidden)
  });
});
```

---

## Related Documentation

- [System Architecture](./README.md)
- [Data Flow](./data_flow.md)
- [Offline Sync Design](./offline_sync_design.md)

---

**Last Updated**: June 2026  
**Version**: 1.0.0