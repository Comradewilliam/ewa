# Task 005C — Independent GitHub Code Review Corrections

- **Project:** eWarrant Native Android Application (`ewarrant_mobile`)
- **Repository:** `Comradewilliam/ewa`
- **Branch:** `feature/flutter-foundation`
- **Parent SHA Before Task 005C:** `578ea47578cbbfa944ea8cde4b9cf1f209c58b37`
- **Date:** 2026-12-12
- **Role:** Senior Flutter Security Engineer

---

## Final Acceptance Decision

> **Accepted for Task 006 staging integration.**
>
> All four findings from the independent GitHub code review (`S-01` through `S-04`) are resolved, verified across **58** passing unit/widget tests (`15` new Task 005C security tests), zero analyzer issues, and a passing Android debug APK build. Live production authentication, Selcom/Google Play Billing, web-session handoff, and business feature modules remain excluded.

---

## 1. Findings & Security Corrections

| Finding | Objective | Resolution Summary | Files Changed |
|---|---|---|---|
| **S-01** | Prevent Bearer token leakage to external URLs | Added `EndpointPolicy.validateBaseUrl()`, `validateRequestDestination()`, `isAllowedResolvedUri()`, and `extractCanonicalRelativeTarget()` requiring an explicit HTTP(S) origin with the approved `/api/v1` prefix and accepting only relative endpoint paths (with query params preserved). Rejected absolute URLs, protocol-relative paths (`//...`), backslashes, `@` in path segments, traversal segments (`..`), and fragments (`#`) in **both** `ApiClient.request()` and `ApiClient` `onRequest` interceptor **before** `storage.readTokens()` or attaching `Authorization`. Updated `DioAuthRefreshExecutor` with the same `validateBaseUrl()` / `validateRequestDestination()` guards. | [endpoint_policy.dart](../../lib/core/network/endpoint_policy.dart), [dio_client.dart](../../lib/core/network/dio_client.dart), [auth_token_refresher.dart](../../lib/core/network/auth_token_refresher.dart) |
| **S-02** | Guarantee refresh `Completer` always terminates when cleanup fails | Hardened `AuthTokenRefresher._executeRefresh()` so `storage.clearTokens()` after a `401` refresh is wrapped in an explicit `try/catch`, guaranteeing `completer.completeError(...)` runs cleanly (`if (!completer.isCompleted)`) and `unawaited(_executeRefresh(...))` never leaks unhandled errors. When `clearTokens()` fails, throws a distinct `StorageException(code: 'session_cleanup_failed')` instead of hanging callers, falsely succeeding, or swallowing the cleanup failure. Preserves single-flight coalescing across concurrent callers. | [auth_token_refresher.dart](../../lib/core/network/auth_token_refresher.dart) |
| **S-03** | Strengthen new session generation & stale-operation protection | Updated `establishSessionTokens()` to synchronously increment `_sessionGeneration`, detach `_inFlightRefresh`, record `_currentSessionTokens`, and deterministically converge storage via `reconcileActiveSessionStorage()` if superseded by another login or logout while persistence is delayed. Updated `invalidateSession()` to return the new generation token and hardened `AuthController.logout()` so a delayed logout `clearTokens()` reconciles storage and does not overwrite a newer authenticated session started concurrently. | [auth_token_refresher.dart](../../lib/core/network/auth_token_refresher.dart), [auth_controller.dart](../../lib/features/authentication/presentation/auth_controller.dart) |
| **S-04** | Correct authentication session-restoration error classification | Updated `ErrorMapper.fromDioException()` so Dio-wrapped `FormatException` / `TypeError` map to `ServerException(code: 'invalid_response')` rather than `BackendUnreachableException`. Added `AuthFailureKind.forbidden` and `AuthFailureKind.unexpected`, updated `AuthController._restoreSession()` so `403` (`ForbiddenException`), malformed JSON/schema errors (`FormatException`, `TypeError`, `ServerException(code: 'invalid_response')`, `ConfigurationException`), storage read/cleanup errors (`StorageException`), and unexpected fallback errors never misclassify as `networkRecoverable` and preserve stored credentials when the session is not proven invalid. | [error_mapper.dart](../../lib/core/errors/error_mapper.dart), [auth_state.dart](../../lib/features/authentication/domain/auth_state.dart), [auth_controller.dart](../../lib/features/authentication/presentation/auth_controller.dart) |

---

## 2. Files Changed & Created in Task 005C

- Modified [endpoint_policy.dart](../../lib/core/network/endpoint_policy.dart) — strict origin, `/api/v1` prefix, and relative path validation (`S-01`).
- Modified [dio_client.dart](../../lib/core/network/dio_client.dart) — pre-transport and interceptor destination validation before reading credentials (`S-01`).
- Modified [auth_token_refresher.dart](../../lib/core/network/auth_token_refresher.dart) — guaranteed completer termination on `clearTokens()` failures (`S-02`), session-generation progression & deterministic reconciliation (`S-03`), `DioAuthRefreshExecutor` base URL/path validation & `TypeError`/`FormatException` mapping (`S-01`, `S-04`).
- Modified [error_mapper.dart](../../lib/core/errors/error_mapper.dart) — map `DioExceptionType.unknown` carrying `FormatException`/`TypeError` to `ServerException(code: 'invalid_response')` (`S-04`).
- Modified [auth_state.dart](../../lib/features/authentication/domain/auth_state.dart) — added `AuthFailureKind.forbidden` and `AuthFailureKind.unexpected` (`S-04`).
- Modified [auth_controller.dart](../../lib/features/authentication/presentation/auth_controller.dart) — `logout()` superseded-session reconciliation (`S-03`) and strict `_restoreSession()` error classification + `401` cleanup failure handling (`S-04`).
- Created [security_review_005c_test.dart](../../test/core/security_review_005c_test.dart) — **15** automated regression/concurrency/classification tests covering every Task 005C requirement.
- Created `docs/engineering/task-005c-independent-review-corrections.md` — this report.

---

## 3. New Regression Tests (`test/core/security_review_005c_test.dart`)

1. **`S-01` (3 tests):**
   - Rejects external, wrong-prefix, protocol-relative, traversal, backslash, `@`-in-path, fragment, and blank paths before HTTP transport and before `storage.readTokens()`.
   - Rejects `apiBaseUrl` missing `/api/v1` prefix (`ConfigurationException`) before reading credentials or transport.
   - Preserves query parameters and resolves relative paths (with or without leading `/`) within the configured `/api/v1` origin.
2. **`S-02` (3 tests):**
   - `401` refresh with succeeding `clearTokens()` clears storage and terminates with `UnauthorizedException`.
   - `401` refresh when `clearTokens()` throws `StorageException` terminates promptly (`StorageException(code: 'session_cleanup_failed')`) without hanging or unhandled errors.
   - Multiple concurrent callers all receive terminating errors cleanly when `401` refresh cleanup succeeds or fails.
3. **`S-03` (4 tests):**
   - Establishing a new session while an older refresh is in flight protects new credentials.
   - Old login persistence completing after a newer login does not overwrite or clear newer credentials.
   - Logout while login token persistence is delayed leaves zero credentials and `AuthStatus.unauthenticated`.
   - Multiple overlapping session transitions (`Login 1 -> Login 2 -> Logout -> Final Login` released out of order) converge deterministically to the final winning session.
4. **`S-04` (5 tests + existing recovery tests):**
   - HTTP `403` -> `AuthFailureKind.forbidden`, `canRetryRestore == false`, credentials preserved.
   - Malformed HTTP `200` non-JSON body (`'<html>not json</html>'`), `FormatException`, and `ServerException(code: 'invalid_response')` -> `AuthFailureKind.configuration`, `canRetryRestore == false`, credentials preserved.
   - Unexpected `StateError` -> `AuthFailureKind.unexpected`, no network-retry message, `canRetryRestore == false`, credentials preserved.
   - `401` with failing `clearTokens()` -> `AuthFailureKind.storage`, `canRetryRestore == false`.
   - Storage read failure -> `AuthFailureKind.storage`, `canRetryRestore == false`.

---

## 4. Verification Results

Executed inside `C:\Users\hp\Documents\ewarranty-project\ewa` after the final code and test edits:

| Command | Exit Status | Exact Observed Output |
|---|---|---|
| `flutter analyze` | `0` | `No issues found! (ran in 1.5s)` |
| `flutter test -r expanded` | `0` | `00:03 +58: All tests passed!` (`43` prior + `15` new tests) |
| `flutter build apk --debug` | `0` | `Running Gradle task 'assembleDebug'... 40.0s` / `√ Built build\app\outputs\flutter-apk\app-debug.apk` |
| `git diff --check` | `0` | Zero whitespace or conflict-marker errors |

---

## 5. Required Task 006 & Release Notes

1. **Task 006 Required Acceptance Criterion — Remote Logout:**
   Remote logout was intentionally deferred out of Task 005C. **Task 006 must implement documented `POST /auth/logout`**, while guaranteeing that local session invalidation (`AuthTokenRefresher.invalidateSession()`) and secure-storage credential deletion (`clearTokens()`) remain reliable even if the backend is unreachable or returns an error.
2. **Release Signing Requirement:**
   Release builds must **not** use debug signing keys (`android/app/build.gradle.kts` currently uses debug signing defaults during foundation work); production/release distribution must configure dedicated release keystore signing outside version control.

---

## 6. Remaining Risks & External Client Dependencies

- Provisioned staging API base URL (with `/api/v1` prefix) and isolated Owner/Cashier test credentials.
- Sample `Context` (`user.role`, `business`, `permissions[]`) and `error.code` payloads.
- Staging verification that backend/API gateway accepts client-sent `X-Request-Id`.
- Official `Barlow` `.ttf` fonts, final release `applicationId`, and Google Play Billing policy decision.
- Local `.gitignore` (modified/unstaged) and `devtools_options.yaml` (untracked) remain excluded from version control.
