# CountyPay API

Node.js/Express API for the CountyPay Flutter client. The API contract is [`docs/architecture/api_contract_v1.yaml`](../docs/architecture/api_contract_v1.yaml); the product-wide implementation order is in [`PRODUCTION_READINESS_PLAN.md`](../PRODUCTION_READINESS_PLAN.md).

## Currently mounted routes

| Route | Purpose |
|---|---|
| `/api/auth/login`, `/refresh`, `/logout`, `/me`, `/change-password`, `/forgot-password`, `/password-reset` | County-issued sign-in and session management |
| `/api/users`, `/api/users/{userId}` | Role-scoped user reads |
| `/api/wards`, `/api/wards/{wardId}` | Role-scoped ward lookup |
| `/api/services`, `/api/services/{serviceId}` | County-scoped active service lookup |
| `/api/transactions`, `/api/transactions/{transactionId}` | Create and read transactions; status is not client-writable |
| `/api/sync/batch`, `/api/sync/queue` | Officer upload and sync summary |
| `/api/dashboard/summary` | Role-scoped revenue summary |
| `/health`, `/api` | Basic health and API metadata |

The M-Pesa operations in the OpenAPI contract are not mounted yet. User/service administration, legacy sync-processing routes, and client-writable payment-status routes are disabled pending their planned implementation and review.

## Local setup

Use a development database name such as `countypay_dev`. The seed runner refuses production and non-development database names, seeds only county/ward reference data and sample services, and creates no users.

1. Install backend dependencies from this directory.
2. Copy `.env.example` to `.env`, set the database connection values, and replace the placeholder values for `JWT_ACCESS_SECRET` and `RATE_LIMIT_HASH_SECRET` with separate random secrets of at least 32 bytes. Keep `.env` out of source control.
3. Create the local database and apply the base schema:

   ```powershell
   createdb countypay_dev
   psql -d countypay_dev -f ..\database\init.sql
   ```

4. Review and apply versioned migrations:

   ```powershell
   npm run db:migrate:status
   npm run db:migrate
   ```

5. Load development reference data and create the first admin with the controlled one-time command:

   ```powershell
   node src/seeds/runSeed.js
   $env:BOOTSTRAP_ADMIN_EMAIL = 'admin@county.go.ke'
   $env:BOOTSTRAP_ADMIN_NAME = 'CountyPay Administrator'
   $env:BOOTSTRAP_ADMIN_PASSWORD = '<unique password from a password manager>'
   $env:BOOTSTRAP_COUNTY_ID = '1'
   npm run admin:bootstrap
   npm run dev
   ```

   Bootstrap values should be supplied through a secret manager or temporary shell and cleared afterward. The command prints only the new user ID.

The seed runner requires both `--reset` and `--confirm-reset` for destructive resets, and still refuses non-development/test databases. See [`src/seeds/README.md`](src/seeds/README.md) and [`scripts/README.md`](scripts/README.md).

## Security model

- Roles, county, ward, active state, and token version come from the current user row in PostgreSQL; JWT role/county claims are not trusted.
- Officers read their own transactions and assigned ward. Supervisors read their assigned ward. CFO/admin reads remain county-scoped.
- Passwords use bcrypt; password reset tokens are stored as hashes and are single-use. Refresh tokens are opaque, stored as hashes, rotated, and revoked as a family on replay.
- Authentication throttling uses shared PostgreSQL counters keyed by HMAC digests. CORS origins and proxy trust must be explicitly configured for production.
- Production requires non-placeholder secrets, verified database TLS, HTTPS email/reset URLs, and exact allowed origins. See `.env.example`.
- Audit events are written for session and password-reset actions. Logs omit request URLs, credentials, and payer details.

## Checks

Run the dependency-free security and authorization unit tests with:

```powershell
node --test test/*.test.js
```

Database migration integration tests and the broader API/payment/sync suites remain part of the production-readiness plan.
