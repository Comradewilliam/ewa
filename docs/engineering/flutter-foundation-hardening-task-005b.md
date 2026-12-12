# Authentication Foundation Hardening Report (Task 005B / 005B-Resume)

- **Project:** eWarrant Native Android Application (`ewarrant_mobile`)
- **Branch:** `feature/flutter-foundation`
- **Authorized Baseline HEAD SHA:** `25e187438354bce1482ecab3cc26889ff6bcb368` (parent / remote baseline: `63f0966e6c4be7ec5474902117b143825325b438`)
- **Date:** 2026-12-12
- **Role:** Senior Flutter Engineer & Engineering Lead

---

## 1. Readiness Decision for Staging Authentication Integration

> **DECISION: READY FOR STAGING AUTHENTICATION INTEGRATION (PENDING CLIENT STAGING & SAMPLE PAYLOAD DELIVERABLES)**
>
> All six Critical/High security and networking defects identified in Task 005A (`C-01`, `C-02`, `H-01`–`H-04`) are **Fixed** and verified across 38 automated tests, zero analyzer issues, and a passing Android debug APK build. Live **production** authentication, business feature modules, payment flows, and web-session handoff remain disabled/excluded as required.

---

## 2. Repository Recovery & Unrelated Local Change Isolation

1. **Authorized Baseline Confirmation:**
   - Local `HEAD` confirmed as `25e187438354bce1482ecab3cc26889ff6bcb368` (`docs(engineering): add independent Flutter foundation audit`), whose parent is `63f0966e6c4be7ec5474902117b143825325b438` (`origin/feature/flutter-foundation`).
   - Previously referenced SHA `f484fa49debda1b6d050a9f50978d8a9ac6ec52e` does not exist in `.git/objects`, local refs/reflogs, or `origin` (`fatal: bad object`) and was excluded per Task 005B-Resume instructions.
2. **Recovered Source File:**
   - `lib/features/dashboard/presentation/cashier_dashboard_shell.dart` had an unstaged worktree deletion (` D`) while `app_router.dart` imports `CashierDashboardShell`.
   - Worktree and staged deletion diffs were preserved outside the repository (`cashier_dashboard_shell_worktree.patch` at 6,127 bytes and `cashier_dashboard_shell_staged.patch` at 0 bytes in conversation scratch recovery storage).
   - Executed `git restore --source=HEAD --staged --worktree -- lib/features/dashboard/presentation/cashier_dashboard_shell.dart` and verified restoration (`Test-Path` = `True`).
3. **Preserved Unrelated Working-Tree Changes (Not Staged/Modified):**
   - `.gitignore`: Preserved existing unstaged modification (`# Widget Preview related` / `.widget_preview/`).
   - `devtools_options.yaml`: Preserved existing untracked DevTools extension config file.

---

## 3. Original Task 005A Defects & Resolutions

| Finding | Severity | Status | Resolution Summary |
|---|---|---|---|
| **C-01** | Critical | **Fixed** | Added `authRefreshExecutorProvider` (`DioAuthRefreshExecutor`) and shared `authTokenRefresherProvider`, wired into both `apiClientProvider` and `AuthController` with zero circular dependencies and no recursive `401` retry interceptor. |
| **C-02** | Critical | **Fixed** | Implemented full `AuthController.initializeSession()` and `retrySessionRestore()` lifecycle: missing tokens -> `unauthenticated`; valid token -> fetches `/context`; expired token -> refreshes via `AuthTokenRefresher` before `/context`; rejected refresh (`401`) -> clears credentials and requires login; timeout/unreachable/`5xx` -> preserves credentials and exposes `AuthFailureKind.networkRecoverable` (`canRetryRestore: true`); `StorageException` -> exposes `AuthFailureKind.storage`. Unknown `Context` schema fields remain safely preserved without invention. |
| **H-01** | High | **Fixed** | Centralized header rules in `EndpointPolicy` (`lib/core/network/endpoint_policy.dart`) and restricted `X-App-Variant` exclusively to `POST /auth/login`. Spoofed/caller headers on all other endpoints are stripped. |
| **H-02** | High | **Fixed** | Separated `refreshSerialized()` failure handling from retry execution inside `ApiClient.onError`. Refresh transport failures (`NetworkTimeoutException`, `BackendUnreachableException`, `ServerException`) and `StorageException` propagate cleanly without falling back to the stale `401` error; original requests are never retried after failed refresh. `AuthTokenRefresher` normalizes errors via `ErrorMapper` and clears tokens only on definitive session-invalidating `401` (`UnauthorizedException`). Also eliminated unlistened `Completer.completeError` crashes by routing single-flight return directly through `completer.future`. |
| **H-03** | High | **Fixed** | Added monotonic `sessionGeneration` counter and `invalidateSession()` on `AuthTokenRefresher`. `AuthController.logout()` invalidates the session generation before clearing secure storage; refreshes started under an older generation throw `UnauthorizedException(code: 'session_invalidated')` instead of persisting rotated tokens or updating state. `initializeSession()` also checks `sessionGeneration` across every async suspension point. |
| **H-04** | High | **Fixed** | Removed `rawDio` getter from `ApiClient` (`_dio` is private) and removed caller `requiresAuth` / `requiresIdempotencyKey` bypass flags from `ApiClient.request()`. Enforced `EndpointPolicy`: omits `Authorization` on `GET /health`, `POST /auth/login`, and `POST /auth/refresh`; requires valid UUID `Idempotency-Key` exclusively on `POST /warrants`, `POST /stock/receipts`, `POST /sales`, and `POST /invoices` (rejecting missing/invalid keys before HTTP transport); strips `Idempotency-Key` elsewhere; restricts `401`-refresh replay (`at most once`) to safe reads and key-preserving idempotent mutations, never replaying arbitrary non-idempotent mutations (`POST /auth/logout`, `POST /devices/push-token`, `PUT /context/store`, etc.). |

---

## 4. Architecture Decisions

1. **Isolated Refresh Executor (`DioAuthRefreshExecutor`):**
   Refresh calls (`POST /auth/refresh`) execute on a dedicated private `Dio` without the `ApiClient` error-retry interceptor. This prevents infinite `401` interceptor recursion and breaks any potential Riverpod provider cycle (`authRefreshExecutorProvider -> authTokenRefresherProvider -> apiClientProvider -> authContextFetcherProvider`).
2. **Completer Single-Flight + Session Generation Epoch:**
   `AuthTokenRefresher.refreshSerialized()` executes `_executeRefresh` into a shared `_inFlightRefresh` `Completer<TokenData>` and returns `completer.future` directly to both initial and coalesced callers. `invalidateSession()` increments `_sessionGeneration` and detaches `_inFlightRefresh` synchronously on `logout()`, preventing token resurrection and guaranteeing generation-1 cleanup cannot overwrite generation-2 logins.
3. **Centralized Endpoint Policy Engine (`EndpointPolicy`):**
   All header scoping (`Authorization`, `X-App-Variant`, `Idempotency-Key`) and retry eligibility are resolved deterministically from `(method, normalizedPath)` inside `EndpointPolicy.resolve(...)` and enforced defensively in both `ApiClient.request()` and `onRequest`/`onError` interceptors.
4. **Conservative `Context.user` Role Handling (`C-02`):**
   Pending client sample JSON payloads (`Client Blocked`), `AuthController._resolveRole()` inspects only explicit `role` values (`business_owner`/`owner`, `cashier`) while safely storing unknown fields in `UserContext` and failing safe to `AuthFailureKind.configuration` rather than guessing Business Owner privileges.

---

## 5. Files Changed & Created

### Created
- [endpoint_policy.dart](../../lib/core/network/endpoint_policy.dart): Centralized OpenAPI header, UUID `Idempotency-Key`, and retry-eligibility policies.
- [auth_hardening_and_policies_test.dart](../../test/core/auth_hardening_and_policies_test.dart): 17 regression/security unit & provider tests covering all Task 005B requirements (`C-01`, `C-02`, `H-01`–`H-04`, `403`/`409`/`429`/cancellation/configuration/storage errors).
- `docs/engineering/flutter-foundation-hardening-task-005b.md`: This verification and hardening report.

### Modified
- [auth_token_refresher.dart](../../lib/core/network/auth_token_refresher.dart): Added `_sessionGeneration` / `invalidateSession()`, normalized `ErrorMapper` error handling, `completer.future` single-flight return fix, and `DioAuthRefreshExecutor`.
- [dio_client.dart](../../lib/core/network/dio_client.dart): Removed `rawDio` and caller security-flag overrides; enforced `EndpointPolicy`; propagated refresh failures without `401` masking; safeguarded at-most-once retry and `Idempotency-Key` preservation.
- [core_providers.dart](../../lib/core/config/core_providers.dart): Added `clockProvider`, `authRefreshExecutorProvider`, `authTokenRefresherProvider`, and `authContextFetcherProvider`; wired `tokenRefresher` into `apiClientProvider`.
- [auth_state.dart](../../lib/features/authentication/domain/auth_state.dart): Added `AuthFailureKind` and `canRetryRestore` metadata.
- [auth_controller.dart](../../lib/features/authentication/presentation/auth_controller.dart): Implemented full `initializeSession()`, `retrySessionRestore()`, generation-synchronized `logout()`, and safe `UserContext` role resolution.
- [login_screen.dart](../../lib/features/authentication/presentation/login_screen.dart): Wired recoverable session-restore retry button (`Retry Session Check`) when `authState.canRetryRestore` is `true`.
- [api_schemas_and_error_handling_test.dart](../../test/core/api_schemas_and_error_handling_test.dart): Supplied explicit UUID `Idempotency-Key` on `POST /warrants` test and asserted `X-App-Variant` absence (`isNull`).
- [secure_storage_and_connectivity_test.dart](../../test/core/secure_storage_and_connectivity_test.dart): Added corrupt stored token JSON -> `StorageException` test.

---

## 6. Explanation of Prior `flutter analyze` Delay (>70s)

During initial safety inspection before recovery, `flutter analyze` remained active past 70 seconds and was cancelled (`task-578`). Subsequent investigation (`Get-Process` + `Measure-Command { flutter analyze }`) established:

1. Even on a clean working tree, `flutter analyze` on this Windows host incurs ~19s CLI/tool startup overhead outside Dart analysis (`Measure-Command`: `20.896s` total wall clock vs Flutter internal report `ran in 1.9s`).
2. At `10:20–10:24 AM`, concurrent IDE Dart Analysis Server and Flutter Widget Preview background runtimes (`dart` PIDs `3856`/`12752`/`19372`/`31880`/`32520`, `dartaotruntime` PID `16148` with `31.5s` CPU, and `dartvm` PID `30548` with `8.0s` CPU) were actively indexing/running alongside `.widget_preview/` and `devtools_options.yaml` creation while `cashier_dashboard_shell.dart` was missing.
3. After restoring `cashier_dashboard_shell.dart` and completing hardening edits, `flutter analyze` ran to completion cleanly in `1.8s` internal analysis time (`No issues found!`).

---

## 7. Automated Verification & Command Results

All commands ran after the final code/test edits inside `C:\Users\hp\Documents\ewarranty-project\ewa`:

| Command | Exit Status | Exact Observed Output |
|---|---|---|
| `flutter analyze` | `0` | `No issues found! (ran in 1.8s)` |
| `flutter test -r expanded` | `0` | `00:04 +38: All tests passed!` (`20` prior + `18` new hardening/storage tests across all 4 test files) |
| `flutter build apk --debug` | `0` | `Running Gradle task 'assembleDebug'... 68.6s` / `Built build\app\outputs\flutter-apk\app-debug.apk` |
| `git diff --check` | `0` | Zero whitespace or conflict-marker errors |

### Verification Coverage vs. Task 005B Matrix
- `apiClientProvider` uses single shared `authTokenRefresherProvider`: **Verified** (`auth_hardening_and_policies_test.dart`)
- Concurrent `401` triggers one refresh, atomic rotation, and at-most-once retry: **Verified**
- Explicit retry eligibility (documented idempotent `POST` preserves `Idempotency-Key`; non-idempotent mutations not replayed; `401`-then-`401` does not loop): **Verified**
- Failed refresh (`401`) clears credentials; timeout & unreachable refresh preserve credentials and surface `NetworkTimeoutException` / `BackendUnreachableException`: **Verified**
- Logout during in-flight refresh cannot resurrect tokens or overwrite `unauthenticated`: **Verified**
- Session restoration (`null` -> `unauthenticated`, valid token -> `/context`, expired -> refresh + `/context`, rejected refresh -> clear + login, offline -> preserved credentials + `canRetryRestore` + `retrySessionRestore()`, `StorageException` -> `AuthFailureKind.storage`): **Verified**
- `X-App-Variant` restricted to `POST /auth/login`; `Authorization` omitted on `/health`, `/auth/login`, `/auth/refresh`; UUID `Idempotency-Key` mandatory on the 4 mutations and stripped elsewhere: **Verified**
- `CancelToken`, `403`, `409`, `429` (`Retry-After`), empty-URL `ConfigurationException`, and corrupt JSON `StorageException`: **Verified**

---

## 8. Remaining Risks & Client Dependencies

- **Outside Task 005B Scope / Previously Flagged in Task 005A:**
  - `X-Request-Id` request header (`M-01`): Client sends it consistently; confirm backend/CORS acceptance on staging.
  - Bundled `Barlow` `.ttf` fonts (`M-02`): Pending official font assets in `assets/fonts/` and `pubspec.yaml`.
  - Local Android toolchain (`M-03`): `flutter doctor -v` previously noted missing Android `cmdline-tools` / license check; debug APK builds succeed via Gradle.
- **Client-Blocked Dependencies (Required Before Staging / Live Integration):**
  1. Provisioned staging API base URL + isolated Owner/Cashier test credentials.
  2. Official sample JSON payloads confirming exact `Context.user` (`role` enum/key), `Context.business`, `Context.permissions[]`, and `error.code` values.
  3. Final confirmed Android release `applicationId` and Google Play Billing policy resolution.
