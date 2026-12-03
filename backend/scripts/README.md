# Controlled administrator bootstrap

Run only after `database/init.sql` and the reviewed database migrations have been applied and the target county has been seeded. The command creates the first active `admin` account once; it refuses to run if an admin already exists.

Set these values in the process environment from an approved secret manager or a temporary local shell, then run:

```powershell
$env:BOOTSTRAP_ADMIN_EMAIL = 'admin@county.go.ke'
$env:BOOTSTRAP_ADMIN_NAME = 'CountyPay Administrator'
$env:BOOTSTRAP_ADMIN_PASSWORD = '<unique password from a password manager>'
$env:BOOTSTRAP_COUNTY_ID = '1'
npm run admin:bootstrap
```

The password must satisfy the shared password policy. Do not save bootstrap values in source control, seed SQL, command history, or logs. The script prints the new user ID only. It uses the same required database and production TLS configuration as the API.
