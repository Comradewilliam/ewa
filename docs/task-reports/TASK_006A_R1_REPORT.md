# Task 006A-R1 — Fail-Closed Session Restoration Gate & Role Contract Hardening Report

- **Project:** eWarrant Native Android Application (`ewarrant_mobile`)
- **Repository:** `Comradewilliam/ewa`
- **Branch:** `feature/flutter-foundation`
- **Baseline Parent Commit SHA:** `5dbc291b03473c78292731dd9bd58e31c760463c`
- **API Base URL:** `https://ewarrant.co.tz/api/v1`
- **Target Verification Device:** Pixel 7a Android Emulator (`emulator-5554`)
- **Date:** 2026-12-13

---

## 1. Security Findings & Corrective Changes

### `S07` — Fail-Closed Protected Requests Until Full Session Readiness
- **Root Cause:** `ApiClient.onRequest` previously rejected protected calls only when `isSessionInvalidated == true`, allowing an `uninitialized` session to read stored tokens directly before restoration completed; additionally, `activateRestoredSession()` activated the session before `GET /context` and role validation succeeded, `_executeRefresh()` flipped `restoring` to `active` before `/context` ran, and `establishSessionTokens()` marked the session active before `replaceTokensAtomically()` finished persisting.
- **Corrective Implementation:**
  1. [auth_token_refresher.dart](../../lib/core/network/auth_token_refresher.dart): Expanded `InMemorySessionState` to `{ uninitialized, restoring, active, invalidated }` with explicit lifecycle methods `beginSessionRestoration()`, `completeSessionRestoration()`, `failSessionRestorationRecoverably()`, and `markNoStoredSession()`.
     - `_executeRefresh()` keeps `InMemorySessionState.restoring` intact during cold-start expired-token refresh until `GET /context` and role validation succeed (`completeSessionRestoration()`).
     - `establishSessionTokens()` holds readiness non-active (`uninitialized`) while `storage.replaceTokensAtomically()` is pending, transitioning to `active` only after persistence completes without being superseded.
     - `reconcileActiveSessionStorage()` preserves pending newer login credentials when overlapping stale transitions reconcile.
  2. [dio_client.dart](../../lib/core/network/dio_client.dart): Enforced fail-closed readiness gating in `ApiClient.onRequest` and `onError` (`401` retry gate):
     - `uninitialized`: rejects all protected requests (`code: 'session_not_ready'`) before reading tokens.
     - `invalidated`: rejects all protected requests (`code: 'session_invalidated'`) before reading tokens.
     - `restoring`: permits **only** bootstrap `GET /context` (and re-checks readiness after `await storage.readTokens()`), rejecting all unrelated endpoints (`GET /warrants`, `/dashboard`, `/me`, mutations) with `code: 'session_restoring'`.
     - `active`: permits protected calls governed by `EndpointPolicy`.
  3. [auth_controller.dart](../../lib/features/authentication/presentation/auth_controller.dart): Added `_controllerOperationEpoch` across `_restoreSession()`, `submitLoginAttempt()`, `refreshSessionContext()`, and `logout()` so delayed restoration cannot overwrite a newer login, and enforced the step-by-step restoration flow (`readTokens -> beginSessionRestoration -> [optional isolated refresh] -> GET /context -> validate role -> completeSessionRestoration -> AuthState.authenticated`). Recoverable failures (`NetworkTimeoutException`, `BackendUnreachableException`, `ForbiddenException`, `ConfigurationException`, malformed payloads) step back out of `restoring` via `failSessionRestorationRecoverably()` while preserving credentials for safe retry.

### `S08` — Contract-Based Role Mapping (Fail-Closed)
- **Root Cause:** `AuthController._resolveRole()` previously mapped unconfirmed `'employee'` to Cashier and fell back to an unverified top-level `context.extra['role']` lookup.
- **Corrective Implementation ([auth_controller.dart](../../lib/features/authentication/presentation/auth_controller.dart), [authenticated_context_summary.dart](../../lib/features/dashboard/presentation/authenticated_context_summary.dart)):**
  - Removed the unconfirmed `'employee'` alias and `extra['role']` fallback.
  - Role resolution now reads **strictly** `Context.user['role']` (exact JSON path: `data.user.role`), matching only confirmed `'business_owner'` / `'owner'` (Business Owner shell) and `'cashier'` (Cashier shell).
  - Unconfirmed `'employee'`, unknown strings, non-strings, missing `'role'`, or missing `'user'` return `null`, invalidate/refuse activation, and surface `AuthFailureKind.configuration` without granting shell access or permissions.
  - **OpenAPI Gap Recorded:** `ewarrant-openapi.yaml` (`3.1.0`, `v1.0.0`) still declares `Context.user` as untyped `object` (`additionalProperties: true`) without enumerating `role` keys/values; live Pixel 7a manual Owner/Cashier smoke testing will confirm exact production JSON values without guessing.

### Context Parsing Hardening ([auth_models.dart](../../lib/features/authentication/domain/auth_models.dart))
- `StoreSummary.fromJson`: Requires `id` to be a positive integer (`> 0`) and `name` to be a non-empty `String` (never assigns silent `id = 0` or arbitrary `.toString()`).
- `UserContext.fromJson`:
  - Preserves OpenAPI optionality when fields are absent or `null`, and preserves valid `additionalProperties` safely in `extra`.
  - Rejects non-Map `user` or `business` objects with `FormatException`.
  - Rejects non-List `permissions` or any non-string / blank permission entry with `FormatException` (no `.toString()` coercion).
  - Rejects non-List `stores` or non-object store entries with `FormatException`.
  - Rejects non-integer or non-positive (`<= 0`) `active_store_id` with `FormatException`.

---

## 2. Files Changed & Created

- Modified [auth_token_refresher.dart](../../lib/core/network/auth_token_refresher.dart) (`InMemorySessionState.restoring`, explicit lifecycle transitions, non-active pending login persistence, test-only helper `markActiveSessionForTest`)
- Modified [dio_client.dart](../../lib/core/network/dio_client.dart) (fail-closed `uninitialized` / `restoring` / `active` / `invalidated` gate in `onRequest` & `onError`)
- Modified [auth_models.dart](../../lib/features/authentication/domain/auth_models.dart) (strict `StoreSummary` and `UserContext` validation)
- Modified [auth_controller.dart](../../lib/features/authentication/presentation/auth_controller.dart) (`_controllerOperationEpoch`, S07 restoration flow, strict S08 `Context.user['role']` contract excluding `employee`)
- Modified [authenticated_context_summary.dart](../../lib/features/dashboard/presentation/authenticated_context_summary.dart) (removed `ctx?.extra['role']` fallback)
- Modified [auth_hardening_and_policies_test.dart](../../test/core/auth_hardening_and_policies_test.dart) (explicit `markActiveSessionForTest` setup for pre-seeded active-session 401 refresh tests)
- Modified [security_review_005d_test.dart](../../test/core/security_review_005d_test.dart) (explicit `markActiveSessionForTest` setup and verification of `restoring` -> `active` lifecycle)
- Created [session_gate_and_role_contract_006a_r1_test.dart](../../test/core/session_gate_and_role_contract_006a_r1_test.dart) (regression tests covering all 15 criteria from Task 006A-R1 Section 5)
- Created `docs/task-reports/TASK_006A_R1_REPORT.md`

---

## 3. Automated Test, Build & Emulator Verification

Executed post-final edit inside `C:\Users\hp\Documents\ewarranty-project\ewa`:

| Check | Exit Status | Exact Observed Output / Details |
|---|---|---|
| `flutter pub get` | `0` | Dependencies resolved cleanly (`Got dependencies!`) |
| `flutter analyze` | `0` | `No issues found! (ran in 4.5s)` |
| `flutter test -r expanded` | `0` | `00:19 +85: All tests passed!` (**85** passing tests across all test files: `77` updated prior tests + `8` new multi-scenario S07/S08 tests covering all 15 criteria; mocked adapters/fake storage only, zero production credentials) |
| `flutter build apk --debug` | `0` | `Running Gradle task 'assembleDebug'... 89.4s` / `√ Built build\app\outputs\flutter-apk\app-debug.apk` |
| `git diff --check` | `0` | Zero whitespace or conflict-marker issues |
| Pixel 7a Emulator Startup (`emulator-5554`) | `0` | Installed updated debug APK (`16.1s`), cold-launched `com.example.ewarrant_mobile.debug/com.example.ewarrant_mobile.MainActivity`; verified focused window and clean startup (`0` fatal/exception logs; no stored tokens -> Login screen cleanly ready) |

---

## 4. Git Isolation & Remaining Live Verification

- Local `.gitignore` (modified/unstaged) and `devtools_options.yaml` (untracked) remain preserved and excluded from Task 006A-R1 commits.
- Live Owner and Cashier logins against `https://ewarrant.co.tz/api/v1` remain for manual developer smoke testing on the Pixel 7a emulator (read-only checks only; no business writes authorized).
