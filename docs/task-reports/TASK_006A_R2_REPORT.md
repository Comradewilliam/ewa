# Task 006A-R2 — Mandatory Session Gate & Refresh Lifecycle Hardening Report

- **Project:** eWarrant Native Android Application (`ewarrant_mobile`)
- **Repository:** `Comradewilliam/ewa`
- **Branch:** `feature/flutter-foundation`
- **Baseline Parent Commit SHA:** `1917cec8bb28c06d92d308730e9e53c1ecd99c1f`
- **API Base URL:** `https://ewarrant.co.tz/api/v1`
- **Target Verification Device:** Pixel 7a Android Emulator (`emulator-5554`)
- **Date:** 2026-12-13

---

## 1. Security Findings & Corrective Changes

### `S09` — Mandatory Session Gate in `ApiClient`
- **Root Cause:** [dio_client.dart](../../lib/core/network/dio_client.dart) previously accepted an optional nullable `AuthTokenRefresher? tokenRefresher`. Any `ApiClient` instantiated without `tokenRefresher` fell through nullable branches in `onRequest` and `onError`, permitting protected requests and token attachment without checking `InMemorySessionState`.
- **Corrective Implementation ([dio_client.dart](../../lib/core/network/dio_client.dart)):**
  1. Made `tokenRefresher` a `required` non-nullable constructor parameter (`required this.tokenRefresher`) and stored field (`final AuthTokenRefresher tokenRefresher`), making it impossible to construct an `ApiClient` without a session refresher.
  2. Removed all nullable bypass branches in `onRequest` and `onError`.
  3. Centralized protected-request readiness rules via `_isPermittedSessionState(tokenRefresher, policy)` and `_buildSessionRejection(...)`:
     - `uninitialized`: rejects all protected requests immediately (`session_not_ready`) before reading secure storage.
     - `invalidated`: rejects all protected requests immediately (`session_invalidated`) before reading secure storage.
     - `restoring`: permits only bootstrap `GET /context`, rejecting all other protected calls (`session_restoring`) before reading storage.
     - `active`: permits protected calls governed by `EndpointPolicy`.
  4. Re-checks both `tokenRefresher.sessionGeneration` and `_isPermittedSessionState(...)` after `await storage.readTokens()` before attaching any `Authorization` header.
  5. Enforces the same readiness and generation checks in `onError` both before invoking `tokenRefresher.refreshSerialized()` and before retrying the request after refresh.
  6. Preserves public endpoints (`/health`, `/auth/login`, `/auth/refresh`) without requiring an active session.
  7. Verified via `apiClientProvider` and `authTokenRefresherProvider` in [core_providers.dart](../../lib/core/config/core_providers.dart) that `ApiClient` and `AuthController` share the single `AuthTokenRefresher` instance.

### `S10` — Restrict Refresh to Valid Session Lifecycles
- **Root Cause:** [auth_token_refresher.dart](../../lib/core/network/auth_token_refresher.dart) previously rejected `InMemorySessionState.invalidated` in `refreshSerialized()`, but allowed `InMemorySessionState.uninitialized` to proceed; worse, `_executeRefresh()` contained an `if (_sessionState != InMemorySessionState.restoring) { _sessionState = InMemorySessionState.active; }` fallback that could promote an `uninitialized` session to `active` upon refresh completion.
- **Corrective Implementation ([auth_token_refresher.dart](../../lib/core/network/auth_token_refresher.dart)):**
  1. `refreshSerialized()` now explicitly rejects `InMemorySessionState.invalidated` (`session_invalidated`), `InMemorySessionState.uninitialized` (`session_not_ready`), and missing in-memory session context (`_currentSessionTokens == null` -> `session_not_ready`) before initiating refresh, invoking `executor`, or modifying storage.
  2. `refreshSerialized()` may execute only in `InMemorySessionState.active` (normal active-session refresh) or `InMemorySessionState.restoring` (authorized cold-start restoration) with non-null in-memory session context.
  3. Removed the fallback state promotion in `_executeRefresh()`; `_executeRefresh()` never transitions a non-active session to `active`, ensuring `restoring` stays `restoring` until `GET /context` and role validation call `completeSessionRestoration()`, while an `active` session remains `active`.
  4. Added `_ensureLifecyclePermittedForRefresh(generation)` checks before reading tokens, after reading tokens, after calling `executor`, and after `replaceTokensAtomically()` so concurrent invalidation or recoverable step-back (`failSessionRestorationRecoverably`) cannot leave stale or unauthorized state. Preserves `session_not_ready` step-backs without clearing credentials in storage.
  5. Hardened `beginSessionRestoration(TokenData storedTokens, ...)` to require non-null `TokenData` and enforce starting strictly from `InMemorySessionState.uninitialized`, tightened `completeSessionRestoration()` to require resolved non-null tokens in `restoring`, and tightened `markNoStoredSession()` / `failSessionRestorationRecoverably()` to clear `_inFlightRefresh` consistently.

---

## 2. Files Changed & Created

- Modified [dio_client.dart](../../lib/core/network/dio_client.dart) (`required AuthTokenRefresher tokenRefresher`, non-null enforcement, pre/post-read readiness & generation checks, 401 retry readiness parity)
- Modified [auth_token_refresher.dart](../../lib/core/network/auth_token_refresher.dart) (reject `uninitialized`, `invalidated`, and missing in-memory context in `refreshSerialized()`, disallow refresh-driven activation, stricter lifecycle transitions)
- Modified [api_schemas_and_error_handling_test.dart](../../test/core/api_schemas_and_error_handling_test.dart) (updated `ApiClient` & active-session refresh test fixtures)
- Modified [auth_hardening_and_policies_test.dart](../../test/core/auth_hardening_and_policies_test.dart) (updated `ApiClient` & active-session refresh test fixtures)
- Modified [security_review_005c_test.dart](../../test/core/security_review_005c_test.dart) (updated `ApiClient` & active-session refresh test fixtures)
- Modified [security_review_005d_test.dart](../../test/core/security_review_005d_test.dart) (updated `ApiClient` constructors with `tokenRefresher`)
- Modified [production_auth_006a_test.dart](../../test/core/production_auth_006a_test.dart) (seeded active session for `DioAuthRefreshExecutor` log redaction test)
- Created [mandatory_session_gate_006a_r2_test.dart](../../test/core/mandatory_session_gate_006a_r2_test.dart) (regression suite covering all 15 criteria from Task 006A-R2 Section 4)
- Created `docs/task-reports/TASK_006A_R2_REPORT.md`

---

## 3. Automated Verification, Build & Emulator Results

Executed post-final code/test edits inside `C:\Users\hp\Documents\ewarranty-project\ewa`:

| Check | Exit Status | Exact Observed Output / Details |
|---|---|---|
| `flutter pub get` | `0` | Dependencies resolved cleanly (`Got dependencies!`) |
| `flutter analyze` | `0` | `No issues found! (ran in 4.1s)` |
| `flutter test -r expanded` | `0` | `00:18 +96: All tests passed!` (**96** passing tests across all suites, including all existing tests and the new `mandatory_session_gate_006a_r2_test.dart` tests; mocked adapters and fake storage only, zero production credentials) |
| `flutter build apk --debug` | `0` | `Running Gradle task 'assembleDebug'... 64.7s` / `√ Built build\app\outputs\flutter-apk\app-debug.apk` |
| `git diff --check` | `0` | Zero whitespace or conflict-marker issues |
| Pixel 7a Emulator (`emulator-5554`) | `0` | `flutter install --debug -d emulator-5554` (`22.6s`); cold launch verified `mCurrentFocus=Window{2e0dfc3 u0 com.example.ewarrant_mobile.debug/com.example.ewarrant_mobile.MainActivity}`, PID `19154`, and `0` `AndroidRuntime:E` or `flutter:E` log entries |

---

## 4. Git & Remaining Verification Notes

- `.gitignore` (unstaged modification) and `devtools_options.yaml` (untracked) remain preserved outside Task 006A-R2 commits.
- No production business writes or automated live logins were executed; manual read-only Owner and Cashier login smoke checks remain on Pixel 7a against `https://ewarrant.co.tz/api/v1`.
- Committed on `feature/flutter-foundation` using message `fix(security): require session lifecycle for protected API and refresh` and pushed to `origin/feature/flutter-foundation`.
