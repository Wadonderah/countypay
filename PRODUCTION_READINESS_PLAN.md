# CountyPay Production Readiness Plan

**Plan date:** 2026-12-03  
**Scope:** Flutter client, Node.js API, PostgreSQL, M-Pesa, offline sync, deployment, and operations.  
**Status:** Repository baseline and security work are in place. Sync/auth reliability fixes and the Flutter auth-first shell are implemented; live collection data and payment processing remain gated.

## Goal

Turn CountyPay into a secure, dependable county revenue collection system. Implement one vertical slice at a time, with each step reviewed and its acceptance gate passed before starting the next step.

The role dashboards and several other workspace pages still show sample totals and people, and their actions are not connected to live repositories. The app now starts through auth state and uses the signed-in role, but those screens must not be treated as live financial records.

## Audit findings that drive the order

- The Flutter, backend, and SQL layers disagree on IDs, field names, response shapes, and some endpoint paths.
- Registration can create privileged accounts without authentication. JWT and database configuration have unsafe fallbacks.
- M-Pesa routes are not mounted; the payment service/config shape and transaction-model calls are inconsistent. Client-accessible status updates can claim a payment is complete.
- Offline sync now consumes the API result envelope and preserves queue rows unless the server explicitly confirms them; broader end-to-end retry and duplicate-upload validation remains.
- Flutter repositories and dependency wiring exist. Auth-first routing, refresh handling, local migration coverage, and live-data states still need more work.
- Flutter now accepts public build configuration through `--dart-define` and no longer bundles `.env` files. The backend lockfile and Git baseline exist; CI and end-to-end API validation remain outstanding.

## Step 0 — Establish a safe source-control baseline

1. Initialize Git and make sure ignore rules protect environment files while allowing seed CSVs and Docker ignore files to be versioned.
2. Review the initial file inventory before the first baseline commit; do not commit `.env`, machine-local configuration, generated output, or credentials.

**Acceptance gate:** Git is initialized; `.env` files are ignored; seed CSVs and `.dockerignore` files are eligible for tracking; local credentials are not committed.

## Step 1 — Freeze the domain, API, and database contracts

1. Publish an OpenAPI contract for auth, users, wards, services, transactions, payments, dashboards, and sync.
2. Standardize JSON casing, endpoint paths, error envelopes, timestamps, pagination, role names, and payment-status values across Flutter and Node.
3. Decide and document identifier handling before migrations. Proposed approach: keep numeric server IDs for existing county/user/service records, use a client-generated UUID as the unique idempotency key for offline-created transactions, and serialize IDs consistently at the API boundary.
4. Represent money without binary floating-point arithmetic. Choose one canonical representation for storage and API transfer and apply it to Dart, Node, and PostgreSQL.
5. Separate payment outcome from sync state. Only trusted server-side M-Pesa confirmation can mark an M-Pesa payment complete; an offline upload must not imply that money was received.
6. Replace one-off schema setup with ordered, versioned migrations. Add tenant-consistent foreign keys/uniqueness and indexes; define transaction state transitions and timezone-safe timestamps.
7. Repair Drift schema declarations and migration upgrades, including indexes and foreign-key behavior.

**Acceptance gate:** Contract tests prove the Flutter models, API payloads, backend models, and database schema agree; migrations work from an empty database and upgrade a populated prior version without losing records.

**Draft route disposition:** Keep and align the documented v1 sign-in/session, ward/user lookup, service lookup, transaction create/list/detail, M-Pesa initiation/callback/status, sync batch, and dashboard summary operations. Remove public self-registration and client-writable transaction status. Retire duplicate server-side sync-processing routes unless a concrete operator workflow requires them. Defer user/service administration and expanded reports to Step 6, with role-specific authorization designed before those endpoints are enabled. This disposition is provisional until Step 1 is frozen.

**Data migration decisions:** Keep existing numeric PostgreSQL primary keys and serialize them as decimal strings in JSON. Add a unique UUID `client_transaction_id` for offline idempotency rather than changing existing primary keys. Add integer minor-unit money fields (`amount_minor`) while retaining legacy decimal columns during cutover; backfill exactly from the existing two-decimal columns, compare totals, switch all writers/readers, then remove old columns in a later cleanup migration. Add separate `payment_status` and `sync_status` columns and backfill historical server transactions as `synced`, while preserving their old payment result. Enforce county consistency with composite foreign keys only after a preflight identifies and resolves existing cross-county references. Use expand/backfill/validate/cutover migrations so the running app is not left writing only one side of a changing contract. Do not reinterpret historical timezone-naive timestamps until the database/session timezone is confirmed; preserve them and add timezone-aware timestamps for new server events.

Keep the database's `users.full_name` intact and expose it as API `name`; map `phone_number` to API `phoneNumber`. Do not split historical full names into first/last columns because that split can corrupt names. User creation and profile changes remain deferred until the controlled administration flow is designed.

## Step 2 — Close security and authorization gaps

1. Restrict account creation to a controlled administrator/bootstrap process; remove public privilege selection.
2. Require strong secrets and production configuration at startup. Remove default passwords/secrets and TLS verification bypasses.
3. Apply request validation, authentication rate limits, password policy, refresh-token rotation/revocation, active-user checks, and safe error responses.
4. Define a role/ward access matrix and test every route, including admin behavior and cross-county access.
5. Enforce tenant ownership in both application queries and database relationships. Record audit events for account, payment, refund, and administrative actions.
6. Allowlist CORS origins, set proxy behavior explicitly, and keep credentials and personal data out of logs.

**Acceptance gate:** Automated tests demonstrate that anonymous users cannot create accounts, roles cannot exceed their authority, disabled users lose access, and no role can read or mutate another county’s records.

## Step 3 — Make backend and payment operations reliable

1. Before running backend checks or container builds, repair the local npm toolchain, generate and commit a lockfile, and move the Docker image to a supported Node.js LTS after checking native dependencies.
2. Align each model/controller with the migrated schema and remove duplicate/unreferenced sync paths.
3. Implement transaction creation with server-side service/ward validation, idempotency, immutable references, and auditable status transitions.
4. Keep M-Pesa initiation disabled until transaction correlation, callback validation, atomic idempotency, and reconciliation are implemented. The currently mounted route exposes authenticated availability status only.
5. Return durable payment states to the client; never accept a client assertion that an M-Pesa payment completed.
6. Make sync processing consume actual payloads, report per-item results, preserve retry state, and safely handle duplicates and partial failures.
7. Add database readiness checks, graceful shutdown, structured/redacted logs, and real health/readiness probes.

**Acceptance gate:** M-Pesa sandbox success, failure, timeout, duplicate-callback, and delayed-callback scenarios pass; sync retry and duplicate-upload tests prove no transaction is lost or double-counted.

## Step 4 — Connect the Flutter foundation

1. Implement data sources/repositories and register them through dependency injection and BLoC providers.
2. Restore auth-first startup and guarded role-based routing. Keep demo screens behind an explicit demo/development flag.
3. Fix login, refresh, logout, error parsing, and endpoint usage against the OpenAPI contract.
4. Configure development/staging/production build defines. Pass only public endpoints and labels to the Flutter client; use secure storage for tokens.
5. Initialize Drift, secure storage, connectivity, and sync services at startup. Add tested migrations, correct indexes/foreign keys, and define local-data protection and logout behavior.
6. Replace hard-coded dashboard data with repository state, loading/error/empty states, and offline indicators.

**Acceptance gate:** The app starts in a signed-out state, can log in against the API, restores a valid session, routes by role, and handles API errors without exposing tokens or personal data.

## Step 5 — Deliver the officer revenue-collection vertical slice

Implement service selection, payer details, cash collection, M-Pesa STK push, pending/success/failure states, receipt preview/share, transaction history, and offline queue/retry. Make pending, completed, failed, reversed/refunded, and unsynced states visible and distinct.

**Acceptance gate:** A tester can complete a cash payment and an M-Pesa sandbox payment, get one receipt per successful transaction, view history, and create/retry offline work without duplicates or lost records.

## Step 6 — Complete other roles and make the product stand out

Build supervisor ward oversight and disputes, then CFO revenue analytics, service/officer management, and reports. Add accessible layouts, English/Swahili localization, county branding, useful low-connectivity behavior, audit-ready receipts, and clear operational status.

**Acceptance gate:** Role-specific screens show only authorized data, meet accessibility checks, and use the same tested API contracts as the officer flow.

## Step 7 — Production release and operations

1. Add CI jobs for Flutter formatting/analyze/tests and backend lint/tests/container build.
2. Add unit, widget, integration, API-contract, database-migration, tenant-isolation, payment-callback, sync-idempotency, and load/failure tests.
3. Build and scan the supported backend container; use managed secrets, TLS, least-privilege database accounts, backups, and tested restore procedures.
4. Add metrics, error monitoring, alerts, audit retention, runbooks, incident response, and release/rollback procedures.
5. Configure signed mobile release builds, privacy/data-retention documentation, and a staged rollout.

**Release gate:** CI is green; migrations and backup restores have been exercised; security and tenant-isolation checks pass; M-Pesa reconciliation is operational; no demo data, secrets, or placeholder routes are present in release builds.

## Working rules

- Work in plan order and do not skip a failed acceptance gate.
- Keep each implementation step small enough to review and test before moving on.
- Update this file’s checkboxes and execution notes as steps complete or decisions change.
- Keep `.env` values and credentials out of source control, logs, screenshots, and generated assets.

## Progress log

- [x] Step 0 — Establish a safe source-control baseline
- [x] Step 1 — Freeze the domain, API, and database contracts
- [x] Step 2 — Close security and authorization gaps
- [ ] Step 3 — Make backend and payment operations reliable
- [ ] Step 4 — Connect the Flutter foundation
- [ ] Step 5 — Deliver the officer revenue-collection vertical slice
- [ ] Step 6 — Complete other roles and product differentiation
- [ ] Step 7 — Production release and operations

**Execution notes:** Initial audit completed 2026-10-28. Step 0 completed 2026-10-28: initialized a local `main` branch and updated `.gitignore`; later verification found the broad `local/` ignore pattern also hid `lib/data/local`, so it was narrowed to `/local/`. `.env` variants remain ignored and the Flutter local-storage source is now eligible for tracking. A baseline commit and backend lockfile have since been added.

Step 1 started 2026-10-28. Drafted `docs/architecture/api_contract_v1.yaml`, the additive backend migration `database/migrations/002_contract_expand.sql`, and the checksum/advisory-lock migration runner and usage notes. Boundary conventions: decimal-string server IDs, UUID client idempotency keys, integer KES minor units, camelCase JSON, role/tenant scope, and separate payment and sync states. Backend user and transaction reads/writes now map the bootstrap schema's `full_name`, `phone_number`, and `mpesa_receipt_number`; transaction create/list/detail and sync batch use server tariff validation, integer KES minor units, per-row results, and separate payment/sync status. Idempotent transaction replays are bound to the original county, officer, ward, and request fields and can still replay after a catalog tariff change. Public registration and the client-writable transaction status endpoint were removed from the intended v1 client surface. Ward, service, user, transaction, sync queue, and dashboard summary responses are being aligned to the documented envelopes and pagination.

Flutter User/Ward parsing and endpoint constants follow camelCase. Transaction and RevenueService domain entities now parse and serialize the v1 money/status fields; legacy display getters remain for the current UI. The invalid `CREATE INDEX` entries were removed from Drift table constraints and replaced with actual `CREATE INDEX IF NOT EXISTS` statements. SQLite foreign-key enforcement is enabled, but local table relationships still need explicit constraints in Step 4. The persisted Drift schema is still v1: integer money, separate payment/sync columns, and stable client IDs need a data-preserving migration in Step 4. Drift code generation could not run because Windows denied reads from the local Pub cache, even after the permission grant; generated files were therefore left untouched.

Step 1 completed 2026-10-28. Redocly's OpenAPI 3.1 specification lint passes. Added backend API serializers and tests for user, ward, service, and transaction response fields; added Flutter domain-model contract tests, and ran an isolated Dart harness because Flutter's test asset bundle is currently blocked by missing `.env.development` and `.env.production` assets. The mounted route/method test, serializer tests, auth/scope tests, and config tests pass (**17 Node tests total**). A separate PGlite PostgreSQL-engine run applied migrations 001–003 to an empty schema and to a populated schema; it verified exact cents backfill, transaction/queue preservation, refresh-session invalidation, legacy amount bridging, and rejection of a cross-county sync reference. The server-side runner was not exercised against a running PostgreSQL service, and no production database was changed; runner/managed-Postgres validation remains part of the later release gate.

Step 2 completed 2026-10-28. Added startup configuration validation, explicit production TLS/origin/proxy requirements, database-backed HMAC rate limits, password policy and reset flow, hashed rotating refresh-token families, auth-version invalidation for access tokens, database-backed active-principal checks, role/ward-scoped reads, audit events, redacted logs, and controlled one-time admin bootstrap. Removed public self-registration, user/service mutation routes, and client-writable transaction status routes. Replaced the unsafe default-user seeder and restricted destructive seed resets to named development/test databases. Added `docs/architecture/authorization_matrix.md`, centralized API serializers, and tests proving route exposure, active-user/version rejection, role restrictions, and county/ward scope across users, wards, services, transactions, dashboard summaries, and sync status. Removed unused role middleware that allowed supervisors through a county-wide ward check or treated an unknown minimum role as valid. **22 Node built-in tests pass**, and **50 backend JavaScript files pass `node --check`**. These are controller/model scope tests with stubbed database queries; they do not replace PostgreSQL-backed API integration or multi-tenant tests in Step 3/7.

Historical note from 2026-10-28: the first audit found no backend lockfile, Flutter environment assets were missing, and analysis reported errors. The backend lockfile and baseline commit were added later; Flutter config now uses build-time defines and does not bundle `.env` files. Current analysis has no source errors, but still reports pre-existing warnings and framework deprecations.

Implementation update 2026-12-03: fixed Flutter auth parsing for the backend's `success/data/tokens` envelope, restored auth-first routing with role checks for officer, supervisor, CFO, and admin accounts, and made logout revoke the refresh-token session before clearing local credentials. Dio now routes 401s to a shared refresh future and no longer logs request/response bodies or headers. Offline queue processing follows `clientTransactionId` and removes an item only after an explicit `syncStatus: synced` result; unassigned officers can no longer be assigned a fallback ward. Added validated bill QR scanning with flash/camera controls and collection-form prefill. The collection and QR code now live in a separate workspace part file. Mounted an authenticated M-Pesa status endpoint only; payment initiation remains disabled. Flutter client configuration is compile-time public data, system theme and landscape layouts are supported, compact-table preference persists locally, and Drift v2 adds indexes through an in-place migration. The workspace uses signed-in account identity and labels dashboard data as illustrative. Live dashboards, broader schema migration coverage, CI, and full collection/payment flows remain unfinished.
