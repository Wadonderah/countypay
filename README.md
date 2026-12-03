# CountyPay

CountyPay is a Flutter client and Node.js/PostgreSQL API for county revenue collection in Kenya. The app includes role-aware officer, supervisor, finance, and county administrator workspaces, an offline transaction queue, and a CountyPay bill QR reader.

## Current state

- Authentication is the app entry point. Each staff member signs in with their own issued account; workspace access follows the role returned by the API and cannot be switched in the UI.
- Bill QR codes use `countypay://bill?v=1&service=...&amountMinor=...&account=...`. Scans are validated and prefill a review form; scanning does not submit a payment.
- M-Pesa payment initiation is disabled. The API exposes an authenticated status endpoint only; the collection screens remain in preview mode until the payment lifecycle and callback reconciliation are complete.
- Dashboard, transaction, ward, service, dispute, and officer pages still contain illustrative sample data. They are not live financial records.
- Local preferences are stored on device. Login tokens use secure storage, and Flutter build configuration contains public endpoints only.

## Run the Flutter app

Install Flutter for the Dart SDK constraint in `pubspec.yaml`, then run:

```powershell
flutter pub get
flutter run -d windows --dart-define=API_BASE_URL=http://localhost:3000/api
```

For Android emulator development, use the emulator host address:

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api --dart-define=WEBSOCKET_URL=http://10.0.2.2:3000
```

Supply public client configuration with `--dart-define` (or the equivalent CI/build configuration). Do not place credentials, signing keys, or private service secrets in Flutter assets or `--dart-define` values.

## Run the API

Use Node.js 24 and PostgreSQL. Copy `backend/.env.example` to `backend/.env`, set local database and JWT secrets, install dependencies, apply migrations, then start the API:

```powershell
Set-Location backend
npm ci
npm run db:migrate
npm run dev
```

Create the first administrator through the controlled bootstrap command documented in `backend/README.md`. Never commit `.env` files. The API health endpoint is `GET /health`.

## Structure

- `lib/` — Flutter presentation, domain, local Drift database, and API repositories.
- `backend/src/` — Express routes, authorization, controllers, and persistence.
- `database/` — PostgreSQL schema and ordered migrations.
- `docs/architecture/` — API contract and authorization decisions.

See [PRODUCTION_READINESS_PLAN.md](PRODUCTION_READINESS_PLAN.md) for the remaining implementation gates and known limitations.
