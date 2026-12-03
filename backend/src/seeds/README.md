# Development database seeds

The seed runner is for local development and tests only. It requires explicit `DB_*` values and refuses to run unless `NODE_ENV` is `development` or `test` and the database name clearly includes `dev`, `development`, `test`, or `local`.

It seeds county/ward reference data and sample revenue services. It never creates user accounts or prints credentials. To create the first administrator, use the one-time controlled bootstrap command documented in `backend/scripts/create-admin.js` and provide its inputs through the process environment.

```powershell
$env:NODE_ENV = 'development'
$env:DB_NAME = 'countypay_dev'
node backend/src/seeds/runSeed.js
```

Reset is destructive and requires both flags. It is accepted only for an explicitly named development/test database:

```powershell
node backend/src/seeds/runSeed.js --reset --confirm-reset
```

Available seed groups are `counties` and `services`. Production data must be loaded through a reviewed, environment-specific process; this script refuses production execution.
