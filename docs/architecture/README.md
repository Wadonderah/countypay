# System Architecture Overview

## Canonical API contract

The current target API contract is defined in [api_contract_v1.yaml](api_contract_v1.yaml). Treat it as the source of truth for endpoint paths, JSON shapes, identifiers, money, and payment/sync states while the implementation is aligned. Existing route and schema docs may describe legacy behavior until Step 1 in the [production readiness plan](../../PRODUCTION_READINESS_PLAN.md) is complete.

## Table of Contents
1. [High-Level Architecture](#high-level-architecture)
2. [System Components](#system-components)
3. [Technology Stack](#technology-stack)
4. [Multi-Tenant Architecture](#multi-tenant-architecture)
5. [Security Architecture](#security-architecture)
6. [Data Flow](#data-flow)
7. [Deployment Architecture](#deployment-architecture)

---

## High-Level Architecture

The County Revenue Collection System follows a **three-tier architecture** with offline-first capabilities:

```
┌─────────────────────────────────────────────────────────────┐
│                     PRESENTATION LAYER                       │
│  ┌──────────────────────────────────────────────────────┐  │
│  │         Flutter Mobile/Web Application               │  │
│  │  - Android, iOS, Web (PWA)                          │  │
│  │  - Offline-first with local Drift database          │  │
│  │  - BLoC state management                            │  │
│  │  - Real-time updates via Socket.io                  │  │
│  └──────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
                            ↕ HTTPS/WSS
┌─────────────────────────────────────────────────────────────┐
│                      APPLICATION LAYER                       │
│  ┌──────────────────────────────────────────────────────┐  │
│  │              Nginx Reverse Proxy                     │  │
│  │  - SSL/TLS termination                              │  │
│  │  - Static file serving (Flutter web build)          │  │
│  │  - API request routing                              │  │
│  └──────────────────────────────────────────────────────┘  │
│                            ↕                                 │
│  ┌──────────────────────────────────────────────────────┐  │
│  │           Node.js + Express.js Backend               │  │
│  │  - RESTful API endpoints                            │  │
│  │  - JWT authentication & authorization               │  │
│  │  - County isolation middleware                      │  │
│  │  - M-Pesa Daraja API integration                    │  │
│  │  - Socket.io real-time server                       │  │
│  └──────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
                            ↕ SQL
┌─────────────────────────────────────────────────────────────┐
│                        DATA LAYER                            │
│  ┌──────────────────────────────────────────────────────┐  │
│  │              PostgreSQL Database                     │  │
│  │  - Multi-tenant with county_id isolation            │  │
│  │  - ACID compliance                                   │  │
│  │  - Row-level security                               │  │
│  │  - Automated backups                                │  │
│  └──────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

---

## System Components

### 1. Frontend (Flutter Application)

**Purpose**: Cross-platform mobile and web application for revenue officers, supervisors, and CFOs.

**Key Features**:
- **Offline-First**: All transactions stored locally in Drift database
- **Automatic Sync**: Background synchronization when online
- **Real-Time Updates**: Socket.io for live dashboard updates
- **Role-Based UI**: Different interfaces for officers, supervisors, and CFOs
- **Payment Integration**: M-Pesa STK push, cash, and card payments
- **Receipt Generation**: PDF receipts with QR codes

**Technology**:
- Flutter 3.x (Dart)
- flutter_bloc (State Management)
- drift (Local Database)
- dio (HTTP Client)
- socket_io_client (WebSocket)
- flutter_secure_storage (Secure Storage)

### 2. Backend (Node.js API Server)

**Purpose**: RESTful API server handling authentication, transactions, and business logic.

**Key Features**:
- **RESTful API**: Standard HTTP endpoints for all operations
- **JWT Authentication**: Secure token-based authentication
- **County Isolation**: Automatic filtering by county_id
- **M-Pesa Integration**: Daraja API for mobile payments
- **Real-Time Events**: Socket.io for dashboard updates
- **Offline Sync**: Batch processing of offline transactions

**Technology**:
- Node.js 18+
- Express.js (Web Framework)
- Socket.io (Real-Time)
- jsonwebtoken (JWT)
- bcrypt (Password Hashing)
- winston (Logging)
- axios (HTTP Client for M-Pesa)

### 3. Database (PostgreSQL)

**Purpose**: Persistent data storage with multi-tenant isolation.

**Key Features**:
- **Multi-Tenant**: All tables include county_id for isolation
- **ACID Compliance**: Guaranteed data consistency
- **Indexing**: Optimized queries with proper indexes
- **Constraints**: Foreign keys and check constraints
- **Migrations**: Version-controlled schema changes

**Core Tables**:
- `counties` - 47 Kenyan counties
- `wards` - County subdivisions
- `users` - System users with roles
- `revenue_services` - Billable services
- `transactions` - Revenue collection records
- `sync_queue` - Offline transaction queue
- `refresh_tokens` - JWT refresh tokens

### 4. Reverse Proxy (Nginx)

**Purpose**: Entry point for all client requests.

**Key Features**:
- **SSL/TLS Termination**: HTTPS encryption
- **Static File Serving**: Flutter web build
- **API Proxying**: Route /api requests to backend
- **WebSocket Support**: Proxy Socket.io connections
- **Load Balancing**: (Future) Multiple backend instances

---

## Technology Stack

### Frontend Stack
| Technology | Purpose | Version |
|------------|---------|---------|
| Flutter | Cross-platform framework | 3.x |
| Dart | Programming language | 3.x |
| flutter_bloc | State management | Latest |
| drift | Local database (SQLite) | Latest |
| dio | HTTP client | Latest |
| socket_io_client | WebSocket client | Latest |
| flutter_secure_storage | Secure storage | Latest |
| qr_code_scanner | QR scanning | Latest |
| pdf | Receipt generation | Latest |

### Backend Stack
| Technology | Purpose | Version |
|------------|---------|---------|
| Node.js | Runtime environment | 18+ |
| Express.js | Web framework | 4.x |
| PostgreSQL | Database | 14+ |
| Socket.io | Real-time communication | 4.x |
| jsonwebtoken | JWT authentication | Latest |
| bcrypt | Password hashing | Latest |
| axios | HTTP client | Latest |
| winston | Logging | Latest |
| pg | PostgreSQL client | Latest |

### Infrastructure Stack
| Technology | Purpose | Version |
|------------|---------|---------|
| Docker | Containerization | Latest |
| Docker Compose | Multi-container orchestration | Latest |
| Nginx | Reverse proxy | Latest |
| Ubuntu Server | Operating system | 20.04+ |

---

## Multi-Tenant Architecture

### County Isolation Strategy

Every county operates as an isolated tenant within the same database:

```
┌─────────────────────────────────────────────────────────┐
│                    User Login                            │
│  - Email: officer@nairobi.ke                            │
│  - Password: ********                                    │
└─────────────────────────────────────────────────────────┘
                         ↓
┌─────────────────────────────────────────────────────────┐
│              JWT Token Generation                        │
│  {                                                       │
│    "user_id": 123,                                      │
│    "county_id": 47,  ← County ID embedded in token     │
│    "role": "officer",                                   │
│    "ward_id": 5                                         │
│  }                                                       │
└─────────────────────────────────────────────────────────┘
                         ↓
┌─────────────────────────────────────────────────────────┐
│           County Isolation Middleware                    │
│  - Extract county_id from JWT                           │
│  - Attach to req.countyId                               │
│  - Validate on every request                            │
└─────────────────────────────────────────────────────────┘
                         ↓
┌─────────────────────────────────────────────────────────┐
│              Database Query Filtering                    │
│  SELECT * FROM transactions                             │
│  WHERE county_id = $1  ← Automatic filtering           │
│  AND status = 'completed'                               │
└─────────────────────────────────────────────────────────┘
```

### Key Principles

1. **JWT-Based Isolation**: County ID embedded in JWT token
2. **Middleware Enforcement**: Every API request validates county_id
3. **Query-Level Filtering**: All queries automatically filter by county_id
4. **No Cross-County Access**: Users can only access their county's data
5. **Socket.io Rooms**: Real-time updates scoped to county rooms

---

## Security Architecture

### Authentication Flow

```
┌──────────┐                                    ┌──────────┐
│  Client  │                                    │  Server  │
└────┬─────┘                                    └────┬─────┘
     │                                                │
     │  1. POST /api/auth/login                      │
     │    { email, password }                        │
     ├──────────────────────────────────────────────>│
     │                                                │
     │                                    2. Verify credentials
     │                                    3. Generate JWT + Refresh Token
     │                                                │
     │  4. Return tokens                             │
     │<──────────────────────────────────────────────┤
     │    { accessToken, refreshToken }              │
     │                                                │
     │  5. Store tokens securely                     │
     │     (flutter_secure_storage)                  │
     │                                                │
     │  6. API Request with JWT                      │
     │    Authorization: Bearer <accessToken>        │
     ├──────────────────────────────────────────────>│
     │                                                │
     │                                    7. Verify JWT
     │                                    8. Extract county_id
     │                                    9. Process request
     │                                                │
     │  10. Response                                 │
     │<──────────────────────────────────────────────┤
     │                                                │
```

### Security Layers

1. **Transport Security**: HTTPS/TLS encryption
2. **Authentication**: JWT with short expiry (15 minutes)
3. **Authorization**: Role-based access control (RBAC)
4. **County Isolation**: Automatic data filtering
5. **Input Validation**: Request body validation
6. **SQL Injection Prevention**: Parameterized queries
7. **Rate Limiting**: Prevent brute force attacks
8. **Secure Storage**: Encrypted local storage for tokens

---

## Data Flow

### Transaction Creation Flow

```
┌─────────────────────────────────────────────────────────┐
│  1. Officer creates transaction (OFFLINE)               │
│     - Select service                                     │
│     - Enter amount                                       │
│     - Choose payment method                             │
└─────────────────────────────────────────────────────────┘
                         ↓
┌─────────────────────────────────────────────────────────┐
│  2. Save to local Drift database                        │
│     - Generate local UUID                               │
│     - Mark as pending_sync                              │
│     - Store transaction details                         │
└─────────────────────────────────────────────────────────┘
                         ↓
┌─────────────────────────────────────────────────────────┐
│  3. Check network connectivity                          │
│     - If ONLINE: Proceed to sync                        │
│     - If OFFLINE: Queue for later sync                  │
└─────────────────────────────────────────────────────────┘
                         ↓ (ONLINE)
┌─────────────────────────────────────────────────────────┐
│  4. Sync to backend                                     │
│     POST /api/transactions                              │
│     - Send transaction data                             │
│     - Include JWT token                                 │
└─────────────────────────────────────────────────────────┘
                         ↓
┌─────────────────────────────────────────────────────────┐
│  5. Backend processing                                  │
│     - Validate JWT                                      │
│     - Extract county_id                                 │
│     - Validate transaction                              │
│     - Save to PostgreSQL                                │
│     - Return server-generated ID                        │
└─────────────────────────────────────────────────────────┘
                         ↓
┌─────────────────────────────────────────────────────────┐
│  6. Update local database                               │
│     - Update with server ID                             │
│     - Mark as synced                                    │
│     - Update sync timestamp                             │
└─────────────────────────────────────────────────────────┘
                         ↓
┌─────────────────────────────────────────────────────────┐
│  7. Real-time notification                              │
│     - Emit Socket.io event to county room               │
│     - Update dashboards in real-time                    │
│     - Notify supervisors/CFOs                           │
└─────────────────────────────────────────────────────────┘
```

See [data_flow.md](./data_flow.md) for detailed flow diagrams.

---

## Deployment Architecture

### Single Server Deployment

```
┌─────────────────────────────────────────────────────────────┐
│                    Ubuntu Server (On-Premise)                │
│                                                              │
│  ┌────────────────────────────────────────────────────┐    │
│  │              Docker Compose Stack                   │    │
│  │                                                     │    │
│  │  ┌──────────────────────────────────────────────┐ │    │
│  │  │  Nginx Container (Port 80/443)               │ │    │
│  │  │  - SSL/TLS certificates                      │ │    │
│  │  │  - Reverse proxy                             │ │    │
│  │  │  - Static file serving                       │ │    │
│  │  └──────────────────────────────────────────────┘ │    │
│  │                      ↓                              │    │
│  │  ┌──────────────────────────────────────────────┐ │    │
│  │  │  Backend Container (Port 3000)               │ │    │
│  │  │  - Node.js application                       │ │    │
│  │  │  - Express.js API                            │ │    │
│  │  │  - Socket.io server                          │ │    │
│  │  └──────────────────────────────────────────────┘ │    │
│  │                      ↓                              │    │
│  │  ┌──────────────────────────────────────────────┐ │    │
│  │  │  PostgreSQL Container (Port 5432)            │ │    │
│  │  │  - Data volume mounted                       │ │    │
│  │  │  - Automated backups                         │ │    │
│  │  └──────────────────────────────────────────────┘ │    │
│  │                                                     │    │
│  └────────────────────────────────────────────────────┘    │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

### Container Communication

- **Nginx → Backend**: Internal Docker network (backend:3000)
- **Backend → PostgreSQL**: Internal Docker network (postgres:5432)
- **External Access**: Only Nginx exposed on ports 80/443
- **Data Persistence**: PostgreSQL data volume for persistence

---

## Performance Considerations

### Database Optimization
- **Indexes**: All foreign keys and frequently queried columns
- **Connection Pooling**: Reuse database connections
- **Query Optimization**: Efficient queries with proper JOINs
- **Partitioning**: (Future) Partition large tables by county_id

### Caching Strategy
- **Client-Side**: Local Drift database caches all data
- **Server-Side**: (Future) Redis for session and query caching
- **Static Assets**: Nginx caching for Flutter web assets

### Scalability
- **Vertical Scaling**: Increase server resources (CPU, RAM)
- **Horizontal Scaling**: (Future) Multiple backend instances with load balancer
- **Database Scaling**: (Future) Read replicas for reporting

---

## Monitoring & Logging

### Application Logging
- **Winston Logger**: Structured logging in backend
- **Log Levels**: error, warn, info, debug
- **Log Rotation**: Daily rotation with 14-day retention
- **Centralized Logs**: All logs stored in `/logs` directory

### Monitoring Metrics
- **API Response Times**: Track endpoint performance
- **Database Query Times**: Identify slow queries
- **Error Rates**: Monitor application errors
- **Transaction Volume**: Track daily/hourly transactions
- **Sync Queue Size**: Monitor offline sync backlog

### Health Checks
- **Backend Health**: GET /api/health
- **Database Health**: Connection pool status
- **M-Pesa Status**: API connectivity check

---

## Disaster Recovery

### Backup Strategy
1. **Database Backups**: Daily automated PostgreSQL dumps
2. **Retention Policy**: 30-day backup retention
3. **Backup Location**: External storage or cloud backup
4. **Recovery Testing**: Monthly backup restoration tests

### High Availability
- **Database Replication**: (Future) PostgreSQL streaming replication
- **Failover**: (Future) Automatic failover to standby server
- **Load Balancing**: (Future) Multiple backend instances

---

## Related Documentation

- [Data Flow Diagrams](./data_flow.md)
- [Offline Sync Design](./offline_sync_design.md)
- [County Isolation Design](./county_isolation_design.md)
- [API Documentation](../api/README.md)
- [Deployment Guide](../deployment/README.md)

---

**Last Updated**: June 2026  
**Version**: 1.0.0
