# Step 2 Review — Auth BLoC Extension

**Commit:** `7f0d43f`  
**Branch:** `main`

---

## Requirements check

### 1. `AuthAuthenticated` must expose `countyName` and `roleName` getters

✅ **Met.**  
`lib/presentation/blocs/auth/auth_state.dart` lines 27–32 add:

```dart
String get countyName => user.kenyanCounty.displayName;
String get roleName    => user.userRole.displayName;
```

Both delegate to `KenyanCounty.displayName` and `UserRole.displayName`, which are present in their respective enum files and exhaustively switch over all values — no missing case can produce a null or throw at runtime for valid enum members.

---

### 2. `AuthSignupState` hierarchy must be separate from `AuthState`

✅ **Met.**  
`lib/presentation/blocs/auth/auth_signup_state.dart` defines `AuthSignupState extends Equatable` — it does **not** extend `AuthState`. The four concrete subclasses (`AuthSignupInitial`, `AuthSignupLoading`, `AuthSignupSuccess`, `AuthSignupError`) all extend `AuthSignupState`. `SignupCubit` is typed `Cubit<AuthSignupState>`, so its emissions are structurally incapable of entering the `AuthCubit`'s stream.

---

### 3. `signUp(name, email, password, role, county, employeeId, wardId?)` on `SignupCubit`

✅ **Met.**  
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

The method emits `AuthSignupLoading`, POSTs to `Endpoints.register`, then emits `AuthSignupSuccess` on 2xx or `AuthSignupError(message)` on any exception. The body serialises `role` via `role.toJson()` and `county` via `county.toJson()`, both of which are defined. `ApiClient.post` wraps every `DioException` as an `ApiException` subclass, so the `catch (e)` branch in `signUp` will correctly extract `e.message` for `ApiException` instances.

---

### 4. `/auth/register` endpoint must be in `Endpoints`

✅ **Met.**  
`lib/data/remote/endpoints.dart` line 12:

```dart
static const String register = '$auth/register';  // → '/api/auth/register'
```

---

### 5. `flutter build web --no-wasm-dry-run` must pass (exit 0)

❌ **BLOCKER — Build did not exit 0.**

The commit message records:

> Build: flutter build web --no-wasm-dry-run exited with code 1  
> Failure was OS error 112 (disk full) writing .dart_tool stamp file — not a code error.

The stated cause is environmental (disk full), not a compilation failure. However, the requirement is unambiguous — exit 0 is required. Exit code 1 means the requirement is not satisfied regardless of the underlying cause. The build must be re-run on a machine with sufficient disk space and recorded as exit 0 before this step can be approved.

**Correction:** Free disk space (or run on a different machine), re-execute `flutter build web --no-wasm-dry-run`, and record the exit code 0 output in the commit/PR evidence.

---

## Summary

| # | Requirement | Status |
|---|-------------|--------|
| 1 | `countyName` and `roleName` getters on `AuthAuthenticated` | ✅ Pass |
| 2 | `AuthSignupState` separate from `AuthState` | ✅ Pass |
| 3 | `signUp(...)` method on `SignupCubit` calling POST `/auth/register` | ✅ Pass |
| 4 | `Endpoints.register` constant | ✅ Pass |
| 5 | `flutter build web --no-wasm-dry-run` exits 0 | ❌ **Blocker** |

**Verdict: CHANGES_REQUESTED**
