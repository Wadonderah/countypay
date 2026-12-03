# CountyPay database migrations

`database/init.sql` creates a new database's bootstrap schema. Numbered files in this directory apply later schema changes. The backend runner records applied filenames and SHA-256 checksums in `public.countypay_schema_migrations`, serializes migration runs with a PostgreSQL advisory lock, and applies each migration and ledger entry in one transaction.

## Fresh database

1. Create the database and apply `database/init.sql` once.
2. Set `DB_HOST`, `DB_NAME`, `DB_USER`, and `DB_PASSWORD` in `backend/.env`.
3. From `backend/`, run `npm run db:migrate:status` to review pending files, then `npm run db:migrate` to apply them.

## Existing database

The original project had no migration ledger, so the runner cannot safely guess whether `001_add_service_type_table.sql` was already applied manually. Inspect the live schema and records first. If and only if migration 001 is fully applied, establish that fact with:

```sh
npm run db:migrate -- --baseline=001_add_service_type_table.sql
npm run db:migrate:status
npm run db:migrate
```

Baselining records files as applied; it does not execute or verify their SQL. Never use it as a shortcut on a fresh or partially migrated database. Back up the database and review the exact pending SQL before applying it.

## Migration rules

- Do not edit a migration after it has been applied. Add a new numbered file; the runner rejects checksum changes.
- Migrations run in filename order and are transactional. Keep non-transactional operations, such as `CREATE INDEX CONCURRENTLY`, in a separately designed deployment step.
- Migration 002 is an additive compatibility change. It retains legacy amount/status columns and bridges writes while API instances are upgraded. Its preflight aborts on cross-county references or non-positive historical transaction amounts; correct data deliberately, then rerun. It does not convert timezone-naive historical timestamps.
- Production uses a least-privilege migration database account with permission to alter the application schema and create the migration ledger. If TLS is enabled, `DB_SSL=true` verifies certificates; configure `DB_SSL_CA` when the provider requires a custom CA.
