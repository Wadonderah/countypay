yes please# County Revenue Collection System - Detailed Implementation Plan

## Executive Summary
Multi-tenant revenue collection system for Kenya's 47 counties. Single server deployment with county_id isolation, offline-first Flutter app, Node.js backend, PostgreSQL database, and M-Pesa integration.

---

## PHASE 1: PROJECT FOUNDATION & DOCUMENTATION (Week 1)

### Root Level Files
1. **README.md** - Project overview, setup instructions, architecture summary
2. **.env** - Environment variables (DB credentials, M-Pesa keys, JWT secret)
3. **.gitignore** - Exclude node_modules, .env, build/, .dart_tool/

### Documentation Structure (`docs/`)

#### Architecture Documentation (`docs/architecture/`)
- **README.md** - System architecture overview
- **high_level_diagram.png** - Flutter ↔ Backend ↔ PostgreSQL diagram
- **data_flow.md** - Request flow, offline sync, real-time updates
- **offline_sync_design.md** - Conflict resolution, queue management
- **county_isolation_design.md** - JWT + middleware + query filtering

#### Component Documentation (`docs/components/`)
- **README.md** - Component index
- **ui_components.md** - Widget library, design tokens
- **data_models.md** - User, Transaction, Service, Ward entities
- **services.md** - Auth, Transaction, M-Pesa, Sync services

#### Decision Records (`docs/decisions/`)
- **README.md** - ADR index
- **why_flutter.md** - Cross-platform + offline-first
- **why_drift.md** - Local storage choice
- **why_socketio.md** - Real-time dashboards
- **why_county_isolation.md** - Multi-tenant security
- **why_local_backend.md** - On-premise deployment
- **why_mpesa_only.md** - Payment focus

#### User Stories (`docs/user_stories/`)
- **README.md** - Roles and personas
- **officer_stories.md** - Revenue collection workflows
- **supervisor_stories.md** - Ward oversight
- **cfo_stories.md** - County-wide analytics

---

## PHASE 2: DATABASE SCHEMA & BACKEND INFRASTRUCTURE (Week 1-2)

### Database Setup (`database/`)

#### Core Files
1. **README.md** - Multi-tenant design, indexing strategy
2. **init.sql** - All CREATE TABLE statements with county_id isolation

#### Tables to Create in init.sql:
```sql
-- Core tables with county_id isolation
- counties (id, name, code)
- wards (id, county_id, name, code)
- users (id, county_id, email, password_hash, role, ward_id)
- revenue_services (id, county_id, name, amount, service_type)
- transactions (id, county_id, transaction_ref, officer_id, ward_id, service_id, amount, payment_method, status)
- sync_queue (id, county_id, transaction_id, payload, retry_count, status)
- refresh_tokens (id, user_id, token, expires_at)
```

#### Seed Data (`database/seed_data/`)
3. **counties.csv** - 47 counties (Nairobi, Mombasa, Kisumu, etc.)
4. **wards.csv** - Sample wards for 5-10 counties initially

#### Migrations (`database/migrations/`)
5. **001_add_service_type_table.sql** - Example migration

### Backend Infrastructure Setup (`backend/`)

#### Root Backend Files
1. **README.md** - Backend architecture, API documentation
2. **package.json** - Dependencies (express, socket.io, pg, jsonwebtoken, bcrypt, axios)
3. **Dockerfile** - Node.js container setup
4. **.dockerignore** - Exclude node_modules, .env
5. **.env.example** - Template for environment variables

---

## PHASE 3: BACKEND API DEVELOPMENT - CORE (Week 2-3)

### Backend Source Structure (`backend/src/`)

#### Entry Points
1. **index.js** - Server startup, port binding
2. **app.js** - Express app configuration, middleware, routes

#### Configuration (`backend/src/config/`)
3. **db.js** - PostgreSQL connection pool
4. **jwt.js** - JWT signing/verification config
5. **cors.js** - CORS configuration
6. **socket.js** - Socket.io setup
7. **mpesa.js** - M-Pesa Daraja API credentials
8. **logger.js** - Winston logger setup

#### Middleware (`backend/src/middleware/`)
9. **auth.js** - JWT verification middleware
10. **countyIsolation.js** - Extract county_id from JWT, attach to req
11. **roleGuard.js** - Role-based access control (officer/supervisor/cfo)
12. **validation.js** - Request body validation
13. **errorHandler.js** - Global error handling

#### Models (`backend/src/models/`)
14. **Transaction.js** - Transaction CRUD with county_id filtering
15. **User.js** - User CRUD with county_id filtering
16. **Ward.js** - Ward queries with county_id filtering
17. **County.js** - County queries
18. **RevenueService.js** - Service CRUD with county_id filtering
19. **SyncQueue.js** - Sync queue management

#### Controllers (`backend/src/controllers/`)
20. **authController.js** - login, register, refresh token, logout
21. **transactionController.js** - create, list, get by ID, update status
22. **dashboardController.js** - revenue summaries, charts data
23. **syncController.js** - batch upload offline transactions
24. **serviceController.js** - CRUD for revenue services
25. **userController.js** - CRUD for users (CFO only)

#### Routes (`backend/src/routes/`)
26. **auth.js** - POST /api/auth/login, /register, /refresh, /logout
27. **transactions.js** - GET/POST /api/transactions
28. **dashboard.js** - GET /api/dashboard/summary, /revenue-chart
29. **sync.js** - POST /api/sync/batch
30. **services.js** - GET/POST/PUT/DELETE /api/services
31. **wards.js** - GET /api/wards
32. **users.js** - GET/POST/PUT/DELETE /api/users

#### County Isolation (`backend/src/isolation/`)
33. **README.md** - Isolation strategy explanation
34. **jwt_middleware.js** - Extract county_id from JWT
35. **county_filter.js** - Helper to add WHERE county_id = $1 to queries

---

## PHASE 4: BACKEND PAYMENT & REAL-TIME (Week 3-4)

### M-Pesa Integration (`backend/src/payment/`)
1. **README.md** - Daraja API flow documentation
2. **mpesa_service.js** - STK push, query transaction status
3. **callback_handler.js** - Handle M-Pesa callbacks

### M-Pesa Controller & Routes
4. **mpesaController.js** - initiate STK push, handle callback
5. **mpesa.js** (routes) - POST /api/mpesa/stk-push, /callback

### Real-time Features (`backend/src/realtime/`)
6. **README.md** - Socket.io rooms per county
7. **index.js** - Socket.io connection handling
8. **county_rooms.js** - Join/leave county-specific rooms

### Sync Service (`backend/src/sync/`)
9. **README.md** - Offline batch upload strategy
10. **sync_controller.js** - Process pending transactions

### Utilities (`backend/src/utils/`)
11. **generateReceipt.js** - PDF receipt generation
12. **helpers.js** - Common utility functions

### Seed Scripts (`backend/src/seeds/`)
13. **README.md** - Seeding instructions
14. **counties_wards.sql** - Insert 47 counties + wards
15. **default_services.sql** - Common revenue services
16. **default_users.sql** - Test users for each role
17. **runSeed.js** - Node script to run all seeds

---

## PHASE 5: FLUTTER FRONTEND - CORE ARCHITECTURE (Week 4-5)

### Frontend Root (`frontend/`)
1. **README.md** - Frontend architecture, BLoC pattern, offline-first
2. **pubspec.yaml** - Dependencies (flutter_bloc, drift, dio, socket_io_client, qr_code_scanner)
3. **.env** - API base URL, WebSocket URL
4. **.gitignore** - Flutter-specific ignores

### Platform Configuration

#### Android (`frontend/android/`)
5. **AndroidManifest.xml** - Permissions (internet, camera, bluetooth)
6. **build.gradle** - Android SDK config
7. **google-services.json** - (Optional) Firebase config

#### iOS (`frontend/ios/`)
8. **Info.plist** - NSAppTransportSecurity, camera usage description
9. **Podfile** - iOS dependencies

#### Web (`frontend/web/`)
10. **index.html** - PWA meta tags
11. **manifest.json** - PWA configuration
12. **favicon.png** - App icon
13. **icons/** - PWA icons (192x192, 512x512)

### Core Flutter Files (`frontend/lib/`)
14. **README.md** - Layer mapping (presentation → domain → data)
15. **main.dart** - Entry point, initialize services
16. **app.dart** - MaterialApp, router, themes

### Configuration (`frontend/lib/config/`)
17. **themes.dart** - Light/dark themes, color schemes
18. **routes.dart** - Route constants
19. **app_router.dart** - GoRouter or Navigator 2.0 setup

---

## PHASE 6: FLUTTER FRONTEND - DATA & DOMAIN LAYERS (Week 5-6)

### Domain Layer (`frontend/lib/domain/`)

#### Entities (`frontend/lib/domain/entities/`)
1. **user.dart** - User entity (id, email, role, county_id, ward_id)
2. **transaction.dart** - Transaction entity
3. **ward.dart** - Ward entity
4. **revenue_service.dart** - Service entity
5. **dashboard_summary.dart** - Dashboard data entity

#### Repository Interfaces (`frontend/lib/domain/repositories/`)
6. **auth_repository_interface.dart** - login, register, logout methods
7. **transaction_repository_interface.dart** - CRUD methods
8. **sync_repository_interface.dart** - sync methods
9. **service_repository_interface.dart** - service CRUD methods

### Data Layer (`frontend/lib/data/`)

#### Local Storage (`frontend/lib/data/local/`)
10. **README.md** - Drift offline storage explanation
11. **database.dart** - Drift database definition
12. **drift_tables.dart** - Table definitions matching backend schema
13. **dao/transactions_dao.dart** - Transaction data access object
14. **dao/sync_queue_dao.dart** - Sync queue DAO
15. **dao/revenue_services_dao.dart** - Services DAO
16. **migrations/migration_1_to_2.dart** - Example migration

#### Remote API (`frontend/lib/data/remote/`)
17. **README.md** - API client documentation
18. **api_client.dart** - Dio HTTP client setup
19. **endpoints.dart** - API endpoint constants
20. **refresh_token_interceptor.dart** - Auto-refresh JWT
21. **websocket_client.dart** - Socket.io client

#### Repository Implementations (`frontend/lib/data/repositories_impl/`)
22. **auth_repository_impl.dart** - Implements auth interface
23. **transaction_repository_impl.dart** - Local + remote transaction logic
24. **sync_repository_impl.dart** - Offline sync implementation
25. **mpesa_repository_impl.dart** - M-Pesa payment logic
26. **dashboard_repository_impl.dart** - Dashboard data fetching
27. **service_repository_impl.dart** - Service CRUD implementation

### Core Utilities (`frontend/lib/core/`)

#### Network (`frontend/lib/core/network/`)
28. **connectivity_checker.dart** - Check online/offline status
29. **websocket_client.dart** - WebSocket connection management

#### Secure Storage (`frontend/lib/core/secure_storage/`)
30. **jwt_storage.dart** - Secure JWT storage (flutter_secure_storage)
31. **secure_storage_web.dart** - Web-specific secure storage

#### Utilities (`frontend/lib/core/utils/`)
32. **constants.dart** - App constants
33. **formatters.dart** - Date, currency formatters
34. **helpers.dart** - Common helper functions
35. **platform_utils.dart** - Platform-specific utilities

#### Environment (`frontend/lib/core/env/`)
36. **env.dart** - Environment variables
37. **env_config.dart** - Config per environment (dev/prod)

---

## PHASE 7: FLUTTER FRONTEND - PRESENTATION LAYER (Week 6-8)

### State Management (`frontend/lib/presentation/blocs/`)

#### Auth BLoC
1. **auth/auth_cubit.dart** - Login, logout, token refresh logic
2. **auth/auth_state.dart** - Auth states (authenticated, unauthenticated, loading)

#### Transaction BLoC
3. **transaction/transaction_cubit.dart** - Create, list, update transactions
4. **transaction/transaction_state.dart** - Transaction states

#### Dashboard BLoC
5. **dashboard/dashboard_cubit.dart** -Fetch dashboard data
6. **dashboard/dashboard_state.dart** - Dashboard states

#### Sync BLoC
7. **sync/sync_cubit.dart** - Trigger sync, monitor sync status
8. **sync/sync_state.dart** - Sync states (syncing, synced, error)

#### M-Pesa BLoC
9. **mpesa/mpesa_cubit.dart** - Initiate STK push, check status
10. **mpesa/mpesa_state.dart** - M-Pesa payment states

#### Service Catalog BLoC
11. **service_catalog/service_cubit.dart** - Fetch services
12. **service_catalog/service_state.dart** - Service states

#### Wards BLoC
13. **wards/wards_cubit.dart** - Fetch wards
14. **wards/wards_state.dart** - Wards states

### Screens (`frontend/lib/presentation/screens/`)

#### Authentication Screens (`auth/`)
15. **login_screen.dart** - Email/password login
16. **forgot_password_screen.dart** - Password reset

#### Officer Screens (`officer/`)
17. **officer_dashboard.dart** - Today's collections, quick actions
18. **new_payment_screen.dart** - Select service, enter amount, payer details
19. **payment_method_screen.dart** - Choose M-Pesa/Cash/Card
20. **transaction_history.dart** - List of transactions with filters
21. **receipt_preview.dart** - Show receipt before printing/sharing
22. **qr_scanner_screen.dart** - Scan QR codes for payments

#### Supervisor Screens (`supervisor/`)
23. **supervisor_dashboard.dart** - Ward performance overview
24. **ward_performance.dart** - Detailed ward analytics
25. **disputes_list.dart** - Handle disputed transactions

#### CFO Screens (`cfo/`)
26. **cfo_dashboard.dart** - County-wide revenue overview
27. **reports_screen.dart** - Generate and export reports
28. **analytics_screen.dart** - Charts and trends
29. **manage_services_screen.dart** - CRUD for revenue services
30. **manage_officers_screen.dart** - CRUD for users

#### Shared Screens (`shared/`)
31. **profile_screen.dart** - User profile, settings
32. **offline_banner.dart** - Show when offline
33. **custom_app_bar.dart** - Reusable app bar
34. **bottom_nav_bar.dart** - Role-based navigation

### Widgets (`frontend/lib/presentation/widgets/`)
35. **revenue_chart.dart** - Bar/line charts for revenue
36. **transaction_list_tile.dart** - Transaction item widget
37. **role_guard.dart** - Show/hide based on role
38. **loading_overlay.dart** - Full-screen loading indicator
39. **service_dropdown.dart** - Service selection dropdown
40. **mpesa_pin_dialog.dart** - M-Pesa PIN input dialog
41. **empty_state.dart** - Empty list placeholder

### Assets (`frontend/assets/`)
42. **images/logo.png** - App logo
43. **images/splash.png** - Splash screen image
44. **images/county_icons/** - County-specific icons
45. **fonts/** - Custom fonts (if any)
46. **translations/** - i18n JSON files

---

## PHASE 8: NGINX & INFRASTRUCTURE (Week 8-9)

### Nginx Configuration (`nginx/`)
1. **README.md** - Nginx setup documentation
2. **nginx.conf** - Reverse proxy config (serve Flutter web, proxy /api to backend)
3. **Dockerfile** - Nginx container
4. **html/** - Flutter web build output directory

### Docker Infrastructure (`infrastructure/`)
5. **README.md** - Docker Compose documentation
6. **docker-compose.yml** - Development setup (PostgreSQL, Backend, Nginx)
7. **docker-compose.prod.yml** - Production overrides

### Deployment Scripts (`scripts/`)
8. **build_and_run.sh** - Build and start all containers
9. **backup_db.sh** - PostgreSQL backup script
10. **seed_local.sh** - Run database seeds locally

---

## PHASE 9: TESTING (Week 9-10)

### Backend Tests (`backend/test/`)
1. **unit/** - Unit tests for services, models
2. **integration/** - API endpoint tests
3. **e2e/** - End-to-end tests

### Frontend Tests (`frontend/test/`)
4. **unit/** - Unit tests for BLoCs, repositories
5. **widget/** - Widget tests for screens
6. **integration/** - Integration tests

---

## PHASE 10: FINAL INTEGRATION & DEPLOYMENT (Week 10-11)

### Final Tasks
1. Complete all seed data (47 counties, ~1450 wards)
2. Production environment configuration
3. SSL certificate setup
4. Backup and monitoring setup
5. User acceptance testing
6. Performance optimization
7. Security audit
8. Documentation review
9. Deployment to production server
10. Training materials for end users

---

## File Count Summary

| Category | File Count |
|----------|------------|
| Documentation | 25 files |
| Database | 8 files |
| Backend | 45 files |
| Frontend - Core | 37 files |
| Frontend - Presentation | 46 files |
| Infrastructure | 11 files |
| Tests | 6 directories |
| **TOTAL** | **~178 files** |

---

## Technology Stack

### Frontend
- Flutter 3.x
- flutter_bloc (state management)
- drift (local database)
- dio (HTTP client)
- socket_io_client (real-time)
- qr_code_scanner
- flutter_secure_storage
- pdf (receipt generation)

### Backend
- Node.js 18+
- Express.js
- Socket.io
- PostgreSQL 14+
- jsonwebtoken
- bcrypt
- axios (M-Pesa API)
- winston (logging)

### Infrastructure
- Docker & Docker Compose
- Nginx
- PostgreSQL

---

## Development Timeline

| Phase | Duration | Deliverables |
|-------|----------|--------------|
| Phase 1 | Week 1 | Documentation complete |
| Phase 2 | Week 1-2 | Database schema, backend setup |
| Phase 3 | Week 2-3 | Core API endpoints |
| Phase 4 | Week 3-4 | M-Pesa integration, real-time |
| Phase 5 | Week 4-5 | Flutter architecture |
| Phase 6 | Week 5-6 | Data & domain layers |
| Phase 7 | Week 6-8 | UI screens & state management |
| Phase 8 | Week 8-9 | Infrastructure & deployment |
| Phase 9 | Week 9-10 | Testing |
| Phase 10 | Week 10-11 | Production deployment |

**Total Estimated Time: 11 weeks**

---

## Next Steps

1. Review and approve this plan
2. Set up development environment
3. Create Git repository structure
4. Begin Phase 1: Documentation
5. Switch to Code mode for implementation

---

## Notes

- All files with county_id must enforce isolation at query level
- JWT must include county_id claim
- Offline sync must handle conflicts gracefully
- M-Pesa callbacks must be idempotent
- Real-time updates must be county-scoped
- All APIs must validate county_id matches JWT