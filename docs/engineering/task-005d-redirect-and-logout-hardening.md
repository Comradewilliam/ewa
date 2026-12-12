# Task 005D — Redirect Protection & Logout Failure Hardening

- **Project:** eWarrant Native Android Application (`ewarrant_mobile`)
- **Repository:** `Comradewilliam/ewa`
- **Branch:** `feature/flutter-foundation`
- **Authorized Baseline Parent SHA:** `3a8b617eb111264f43feb0e618e8b736bbe9816e`
- **Date:** 2026-12-12
- **Role:** Senior Flutter Security Engineer

---

## Final Acceptance Verdict

> **Accepted for Task 006 staging authentication integration.**
>
> Both `S-05` (automatic HTTP redirect bypass / token leakage) and `S-06` (local credential cleanup failure during logout or `401` refresh rejection) are resolved and verified across **67** automated tests (including **9** new Task 005D mocked transport, real `IOHttpClientAdapter` loopback `HttpServer`, and delayed-cleanup concurrency tests), zero analyzer issues, and a clean Android debug APK build.

---

## 1. Findings, Root Causes & Corrective Changes

### `S-05` — Secure HTTP Redirect Handling
- **Root Cause:** `ApiClient` and `DioAuthRefreshExecutor` constructed `Dio` with default `followRedirects` (`true`), `maxRedirects` (`5`), and no `3xx` response validation. At the `dart:io` HTTP transport layer, an unvalidated `301`/`302`/`307`/`308` response could automatically follow cross-origin, subdomain, outside-`/api/v1`, or HTTPS-to-HTTP downgrade redirects without re-running `ApiClient` `onRequest` checks.
- **Corrective Changes:**
  1. [endpoint_policy.dart](../../lib/core/network/endpoint_policy.dart): Added `effectivePort()` and `validateRedirectLocation()` enforcing exact scheme, case-insensitive host, effective TCP port, userinfo/fragment/traversal rejection, HTTPS-to-HTTP protocol downgrade blocking, external host/subdomain blocking, and strict `/api/v1/` path prefix containment.
  2. [dio_client.dart](../../lib/core/network/dio_client.dart): Configured `followRedirects: false` and `maxRedirects: 0` on default `BaseOptions`, `ApiClient.request()` `Options`, `onRequest`, and `_dio.fetch` retry options. Added `_isRedirectStatus()` checks in both `onResponse` and `onError` routing through `_tryValidatedManualRedirect()`, which validates `Location` via `validateRedirectLocation()` and rejects all `3xx` responses by default (`unexpected_redirect_rejected`, or specific `unsafe_redirect_destination` / `insecure_redirect_downgrade` / `unsafe_redirect_path` errors). Supports validated manual same-origin `/api/v1` hops (`maxManualRedirects = 2`) only when explicitly opted in via `allowSameOriginRedirect: true` on safe `GET`/`HEAD`/`OPTIONS` calls, stripping sensitive headers before re-entering `onRequest`.
  3. [auth_token_refresher.dart](../../lib/core/network/auth_token_refresher.dart): Disabled redirects (`followRedirects: false`, `maxRedirects: 0`) on `DioAuthRefreshExecutor` `BaseOptions` and `POST /auth/refresh` `Options`, and rejected all `3xx` responses unconditionally (`_rejectRedirectResponse()`).

### `S-06` — Safe Logout When Secure Storage Cleanup Fails
- **Root Cause:** `AuthController.logout()` left `AuthStatus.authenticated` active until `clearTokens()` resolved (or left UI authenticated if `clearTokens()` threw), surfaced no storage failure state, and `ApiClient.onRequest` unconditionally read tokens from `storage.readTokens()` without checking an in-memory validity flag—allowing stale tokens left behind after failed `clearTokens()` (during logout or `401` refresh cleanup) to be reused on subsequent protected requests.
- **Corrective Changes:**
  1. [auth_token_refresher.dart](../../lib/core/network/auth_token_refresher.dart): Introduced `InMemorySessionState` (`uninitialized`, `active`, `invalidated`) shared across `AuthTokenRefresher`, `AuthController`, and `ApiClient` (`isSessionInvalidated`, `hasActiveSession`, `sessionState`), avoiding circular Riverpod dependencies. Added `activateRestoredSession()` (establishing `active` before protected `/context` bootstrap calls) and `markNoStoredSession()`. Updated `invalidateSession()` to mark `InMemorySessionState.invalidated` synchronously, updated `_executeRefresh()` so a `401` refresh rejection marks `invalidated` immediately **before** calling `clearTokens()`, and blocked `refreshSerialized()` once `invalidated`.
  2. [dio_client.dart](../../lib/core/network/dio_client.dart): Updated `ApiClient.onRequest` and `onError` to check `tokenRefresher?.isSessionInvalidated` **before** calling `storage.readTokens()` or injecting `Authorization`, throwing `UnauthorizedException(code: 'session_invalidated')` so stale tokens left after failed cleanup are never reused.
  3. [auth_controller.dart](../../lib/features/authentication/presentation/auth_controller.dart): Updated `logout()` to call `invalidateSession()` and transition immediately out of `AuthStatus.authenticated` (`AuthState.loading()`) before awaiting `clearTokens()`, surface `AuthState.error(..., failureKind: AuthFailureKind.storage)` if deletion fails without claiming cleanup succeeded, and reconcile/preserve any newer authenticated session established while an older `logout()` was delayed. Updated `_restoreSession()` to call `activateRestoredSession()` prior to protected `GET /context` and `markNoStoredSession()` when storage is empty.

---

## 2. Files Changed & Created in Task 005D

- Modified [endpoint_policy.dart](../../lib/core/network/endpoint_policy.dart) — redirect `Location` validation and effective port comparison (`S-05`).
- Modified [dio_client.dart](../../lib/core/network/dio_client.dart) — disabled auto-redirects, `3xx` rejection + opt-in bounded same-origin helper, and in-memory invalidated-session guard before `storage.readTokens()` (`S-05`, `S-06`).
- Modified [auth_token_refresher.dart](../../lib/core/network/auth_token_refresher.dart) — `DioAuthRefreshExecutor` `3xx` & auto-redirect rejection (`S-05`); `InMemorySessionState`, `activateRestoredSession()`, `markNoStoredSession()`, and immediate invalidation before `401` `clearTokens()` (`S-06`).
- Modified [auth_controller.dart](../../lib/features/authentication/presentation/auth_controller.dart) — immediate leave of `authenticated` state on `logout()`, distinct `AuthFailureKind.storage` surfacing on `clearTokens()` failure, newer-session reconciliation during delayed logout, and explicit active-session activation during restoration (`S-06`).
- Created [security_review_005d_test.dart](../../test/core/security_review_005d_test.dart) — **9** regression tests covering `S-05` and `S-06` (`4` redirect tests including real loopback `HttpServer` `302` verification + `5` logout-cleanup and session-validity tests).
- Created `docs/engineering/task-005d-redirect-and-logout-hardening.md` — this report.

---

## 3. New Automated Tests & Verification Results

### Task 005D Regression Coverage ([security_review_005d_test.dart](../../test/core/security_review_005d_test.dart))
1. **`S-05` (4 tests):**
   - Disables automatic redirects (`followRedirects: false`, `maxRedirects: 0`) and rejects `302` redirects to an external domain, an eWarrant subdomain, a path outside `/api/v1` on the original host, and HTTPS-to-HTTP downgrade without sending credentials.
   - Rejects same-origin `/api/v1` `302` by default; supports explicitly opted-in safe `GET` same-origin `/api/v1` manual redirect capped at `maxManualRedirects = 2` (`redirect_loop_rejected`).
   - `DioAuthRefreshExecutor` disables redirects and rejects all `302` targets on `POST /auth/refresh`.
   - Real `Dio` + `IOHttpClientAdapter` against local loopback `dart:io` `HttpServer` verifies `302` redirects are never auto-followed and `Authorization` never reaches the target server (`0` hits).
2. **`S-06` (5 tests):**
   - Logout when `clearTokens()` succeeds invalidates session in memory and transitions to `AuthStatus.unauthenticated`.
   - Logout when `clearTokens()` throws `StorageException` leaves `AuthStatus.authenticated` immediately, surfaces `AuthFailureKind.storage`, marks `hasActiveSession == false` / `isSessionInvalidated == true`, and verifies `ApiClient` refuses stale tokens left on disk (`0` reads, `0` HTTP calls).
   - Definitive `401` refresh followed by failed `clearTokens()` marks session `invalidated` and blocks subsequent `ApiClient` and `refreshSerialized()` calls.
   - Delayed `logout()` (`clearTokens()` paused) does not overwrite or clear a newer authenticated session established via `establishSessionTokens()`.
   - Session restoration explicitly activates in-memory session (`hasActiveSession == true`) before protected `GET /context` runs.

### Executed Command Results (Post-Final Edit)

| Command | Exit Status | Exact Observed Result |
|---|---|---|
| `flutter analyze` | `0` | `No issues found! (ran in 2.4s)` |
| `flutter test -r expanded` | `0` | `00:03 +67: All tests passed!` (`58` prior + `9` new Task 005D tests) |
| `flutter build apk --debug` | `0` | `Running Gradle task 'assembleDebug'... 39.0s` / `√ Built build\app\outputs\flutter-apk\app-debug.apk` |
| `git diff --check` | `0` | Zero whitespace or conflict-marker errors |

---

## 4. Remaining Security Risks & Task 006 Scope Notes

1. **Mandatory Task 006 Feature — Remote `POST /auth/logout`:** Local invalidation and cleanup are hardened and offline-safe, while server-side token revocation via documented `POST /auth/logout` remains intentionally deferred to Task 006 (preserving reliable local cleanup if backend is unreachable).
2. **Release Keystore & Transport Pinning Notes:** Release builds must use dedicated release signing keys rather than debug defaults; TLS certificate pinning is not configured yet and should be evaluated once staging/production certificate lifecycle is confirmed.
3. **External Client Dependencies:** Staging `/api/v1` base URL + isolated Owner/Cashier test credentials, official sample `Context` & `error.code` payloads, staging `X-Request-Id` acceptance confirmation, `Barlow` `.ttf` assets, final Android release `applicationId`, and Google Play Billing policy decision.
4. **Repository Isolation:** Local `.gitignore` (modified/unstaged) and `devtools_options.yaml` (untracked) remain excluded from Task 005D commits.
