# Step 2 Review — Auth BLoC Extension (Pass 2)

**Commits reviewed:** `7f0d43f` (feature) + `12f52fb` (build fix)  
**Branch:** `main`

---

## Build evidence

Commit `7f0d43f` recorded exit code 1 (OS error 112, disk full).  
Commit `12f52fb` records:

> Build: flutter build web --no-wasm-dry-run exited with code 0.

Commit `12f52fb` changes 61 files; it is a combined rebuild-after-disk-free commit that also carries the prior review output files. The diff stat shows no changes to any Step 2 source files (`auth_state.dart`, `auth_signup_state.dart`, `signup_cubit.dart`, `endpoints.dart`). The Step 2 source files at HEAD are confirmed unmodified from `7f0d43f`.

---

## Requirements check

### 1. `AuthAuthenticated.countyName` and `AuthAuthenticated.roleName` getters

**PASS.**  
`lib/presentation/blocs/auth/auth_state.dart`:

```dart
String get countyName => user.kenyanCounty.displayName;
String get roleName    => user.userRole.displayName;
```

Both delegate to `KenyanCounty.displayName` and `UserRole.displayName`, which are exhaustive switch-based getters over their respective enums (established in Step 1). No null or throw path exists for valid enum members.

---

### 2. `AuthSignupState` hierarchy separate from `AuthState`

**PASS.**  
`lib/presentation/blocs/auth/auth_signup_state.dart` declares `abstract class AuthSignupState extends Equatable` — no inheritance from `AuthState`. The four concrete subclasses (`AuthSignupInitial`, `AuthSignupLoading`, `AuthSignupSuccess`, `AuthSignupError`) all extend `AuthSignupState`. `SignupCubit extends Cubit<AuthSignupState>` is structurally incapable of emitting into `AuthCubit`'s `Stream<AuthState>`.

---

### 3. `signUp(name, email, password, role, county, employeeId, wardId?)` on `SignupCubit`

**PASS.**  
`lib/presentation/blocs/auth/signup_cubit.dart` exposes:

```dart
Future<void> signUp({
  required String name,
  required String email,
  required String password,
  required UserRole role,
  required KenyanCounty county,
  required String employeeId,
  String? wardId,
}) async { ... }
```

The method emits `AuthSignupLoading`, POSTs to `api.Endpoints.register` via `ApiClient.post<dynamic>`, then emits `AuthSignupSuccess` on success or `AuthSignupError(message)` on any exception.

Error handling: `ApiException` subclasses expose `.message` directly; all other exceptions (including `NetworkException`, which is not an `ApiException` subclass) fall through to the `.toString().replaceFirst(...)` branch, producing a legible string rather than a rethrow. This is correct.

---

### 4. `/auth/register` in `Endpoints`

**PASS.**  
`lib/data/remote/endpoints.dart`:

```dart
static const String register = '$auth/register'; // → '/api/auth/register'
```

---

### 5. `flutter build web --no-wasm-dry-run` exits 0

**PASS.**  
Commit `12f52fb` message records exit code 0 after freeing disk space. Accepted per review instructions (do not re-run).

---

## Summary

| #   | Requirement                                                  | Status  |
| --- | ------------------------------------------------------------ | ------- |
| 1   | `countyName` and `roleName` on `AuthAuthenticated`           | ✅ Pass |
| 2   | `AuthSignupState` separate from `AuthState`                  | ✅ Pass |
| 3   | `signUp(...)` on `SignupCubit` calling POST `/auth/register` | ✅ Pass |
| 4   | `Endpoints.register` constant                                | ✅ Pass |
| 5   | `flutter build web --no-wasm-dry-run` exits 0                | ✅ Pass |

**Verdict: APPROVED** — All five requirements are satisfied. No blockers.
