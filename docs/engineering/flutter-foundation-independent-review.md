# Flutter Foundation Independent Engineering Verification (Task 005A)

**Project:** eWarrant Native Android Application (`ewarrant_mobile`)  
**Branch Audited:** `feature/flutter-foundation`  
**Audited HEAD SHA:** `63f0966e6c4be7ec5474902117b143825325b438`  
**Audit Date:** 2026-12-12  
**Role:** Senior Flutter Engineer & Engineering Lead

---

## 1. Executive Verdict & Authentication Integration Approval

> [!WARNING]
> **APPROVAL STATUS FOR LIVE AUTHENTICATION INTEGRATION: NOT YET APPROVED (BLOCKED ON PRE-AUTH CODE FIXES + CLIENT DELIVERABLES)**  
> The Flutter project skeleton, Material 3 theme, error mapping, OpenAPI response envelopes, and 20 foundation tests compile and pass, and the Android debug APK builds cleanly. However, **live authentication integration cannot be approved** until six concrete code defects in token wiring, session restoration, header scoping, error propagation, and logout/refresh concurrency (`C-01`, `C-02`, `H-01`–`H-04`) are corrected and verified with end-to-end `ApiClient` tests, alongside outstanding client schema/staging deliverables.

---

## 2. Git Integrity & Commit Reconciliation

- **Active Branch:** `feature/flutter-foundation` (tracks `origin/feature/flutter-foundation`).
- **HEAD SHA Before Audit Commit:** `63f0966e6c4be7ec5474902117b143825325b438` (`docs(engineering): add Flutter foundation report`).
- **Working Tree Status:** Clean (`nothing to commit, working tree clean`; `git diff --check` exited `0`).
- **Untracked `git` Path Check:** Inspected repository root (`Get-ChildItem -Force` and `git status -uall`); **no untracked file or directory named `git` exists** in the working tree (only the standard `.git` directory).
- **Commit Ancestry:**
  ```text
  63f0966 (HEAD -> feature/flutter-foundation) docs(engineering): add Flutter foundation report
  616e807 feat(core): align foundation layout with project skeleton
  68e6c09 feat(core): add networking, initial screens, and foundation tests
  66468a4 feat(ui): add eWarrant design system
  678d482 feat(core): establish application architecture
  1f29aff feat(flutter): initialize Android application
  1119f70 (engineering/client-decisions-update) docs(engineering): record client decisions and Play billing constraints
  773845a docs(api): document official eWarrant API contracts
  ```
- **Reconciliation of Commit History Discrepancies:**
  1. In an earlier interrupted pass, commit `d1c6789` was amended (`68e6c09`) to include `android/gradlew` and `android/gradlew.bat`, replacing `d1c6789` in history.
  2. `docs/engineering/flutter-foundation-report.md` (lines 118–124) lists `1f29aff`–`616e807` and refers to its own commit prospectively because `63f0966` was created immediately after writing the file.
  3. Sibling commits `265511d` (`engineering/api-documentation-audit`) and `a295d91` (`qa/independent-live-audit`) are on separate branches; `feature/flutter-foundation` branched cleanly from `engineering/client-decisions-update` (`1119f70`).

---

## 3. Ranked Findings (`Critical` / `High` / `Medium` / `Low`)

### Critical

- **`C-01`: `AuthTokenRefresher` Is Not Wired into `apiClientProvider`**  
  - **Evidence:** [core_providers.dart](../../lib/core/config/core_providers.dart#L42-L50), [dio_client.dart](../../lib/core/network/dio_client.dart#L26-L27), [dio_client.dart](../../lib/core/network/dio_client.dart#L124-L127)  
  - **Details:** `apiClientProvider` constructs `ApiClient(...)` without passing `tokenRefresher`. Consequently, `tokenRefresher != null` in `onError` (`dio_client.dart:127`) always evaluates to `false` in the wired application, so `401` responses will never trigger serialized token refresh.
  - **Required Correction:** Wire a shared `AuthTokenRefresher` (calling `POST /auth/refresh` with `requiresAuth: false` and mapping errors via `ErrorMapper`) into `apiClientProvider` once live auth integration begins.

- **`C-02`: App Restart (`AuthController.initializeSession`) Discards Stored Tokens**  
  - **Evidence:** [auth_controller.dart](../../lib/features/authentication/presentation/auth_controller.dart#L13-L22), [splash_screen.dart](../../lib/features/authentication/presentation/splash_screen.dart#L26-L34)  
  - **Details:** `initializeSession()` calls `await storage.readTokens();` (`line 17`) without inspecting or storing the result, then unconditionally sets `state = const AuthState.unauthenticated();` (`line 21`). On app restart, any persisted session is silently ignored.
  - **Required Correction:** When live auth is implemented, inspect stored `TokenData` (validate expiry/refreshability and fetch `/context` or `/me` per contract) before routing to Login vs Role Shell.

### High

- **`H-01`: `X-App-Variant` Is Attached Unconditionally to Every Request**  
  - **Evidence:** [dio_client.dart](../../lib/core/network/dio_client.dart#L79), [complete-endpoint-inventory.md](../api-audit/complete-endpoint-inventory.md#L12)  
  - **Details:** `options.headers['X-App-Variant'] ??= _config.appVariant;` runs in `onRequest` for every endpoint. Per `docs/api-audit/complete-endpoint-inventory.md`, `AppVariantHeader` (`X-App-Variant`) is documented **only** on `POST /auth/login`.
  - **Required Correction:** Restrict `X-App-Variant` injection solely to `POST /auth/login` (or an explicit per-request opt-in flag).

- **`H-02`: `onError` Swallows Refresh Failures & Masks Network Errors as `401`**  
  - **Evidence:** [dio_client.dart](../../lib/core/network/dio_client.dart#L129-L142), [auth_token_refresher.dart](../../lib/core/network/auth_token_refresher.dart#L48-L51)  
  - **Details:** `dio_client.dart:139` catches all errors (`catch (_) {}`) thrown by `tokenRefresher!.refreshSerialized()` and falls through to `handler.next(error)`, returning the **original `401` `DioException`** to the caller. If refresh fails due to `NetworkTimeoutException` or `BackendUnreachableException`, the user is wrongly treated as `UnauthorizedException` (`401`). In addition, `AuthTokenRefresher` only clears storage if `error is UnauthorizedException`; any unmapped `DioException` from `executor` would leave stale tokens intact.
  - **Required Correction:** Propagate non-auth refresh failures (timeouts/unreachable) accurately instead of falling back to the stale `401` error, and ensure `TokenRefreshExecutor` always maps HTTP failures to `AppException` via `ErrorMapper`.

- **`H-03`: Logout vs. In-Flight Refresh Race Condition (Token Resurrection)**  
  - **Evidence:** [auth_controller.dart](../../lib/features/authentication/presentation/auth_controller.dart#L97-L100), [auth_token_refresher.dart](../../lib/core/network/auth_token_refresher.dart#L44-L45)  
  - **Details:** `AuthController.logout()` calls `storage.clearTokens()` without invalidating or synchronizing against an active `AuthTokenRefresher.refreshSerialized()`. If `logout()` runs while `executor(stored.refreshToken)` (`line 44`) is awaiting the network, `replaceTokensAtomically(nextTokens)` (`line 45`) can write new tokens back into secure storage **after** logout completed.
  - **Required Correction:** Guard session epoch / cancellation across `AuthTokenRefresher` and `logout()` so stale in-flight refresh completions cannot re-persist tokens after logout.

- **`H-04`: `Idempotency-Key` Scoping & `Authorization` / `rawDio` Safeguards**  
  - **Evidence:** [dio_client.dart](../../lib/core/network/dio_client.dart#L53), [dio_client.dart](../../lib/core/network/dio_client.dart#L81-L91), [dio_client.dart](../../lib/core/network/dio_client.dart#L162-L190)  
  - **Details:** OpenAPI requires `Idempotency-Key` (UUID) exclusively on four endpoints (`POST /warrants`, `POST /stock/receipts`, `POST /sales`, `POST /invoices`). Currently `ApiClient.request()` defaults `requiresIdempotencyKey: false` and `requiresAuth: true`, relying purely on caller discipline—with no guard against omitting `Idempotency-Key` on those four mutations, accidentally sending it on `/auth/*`, or sending `Authorization` on public endpoints (`GET /health`, `POST /auth/login`, `POST /auth/refresh`). Exposing `rawDio` (`line 53`) also allows callers to bypass `ApiClient.request()`.
  - **Required Correction:** Enforce endpoint-level policies (or remove raw `Dio` exposure) so `Idempotency-Key` is mandatory on the 4 documented mutations and omitted elsewhere, and public auth endpoints explicitly bypass `Authorization` injection.

### Medium

- **`M-01`: `X-Request-Id` Request Header Is Undocumented in OpenAPI**  
  - **Evidence:** [dio_client.dart](../../lib/core/network/dio_client.dart#L78), [request-response-schemas.md](../api-audit/request-response-schemas.md#L16)  
  - **Details:** `ApiClient` attaches `X-Request-Id` on every request, whereas OpenAPI documents `request_id` (`^[0-9a-f]{32}$`) only in server response `ResponseMeta`. Confirm backend acceptance / CORS allowance before relying on it.

- **`M-02`: `Barlow` Font Assets Not Bundled (System Font Fallback Active)**  
  - **Evidence:** [app_typography.dart](../../lib/core/theme/app_typography.dart#L9), [pubspec.yaml](../../pubspec.yaml#L77-L95), [assets/fonts/.gitkeep](../../assets/fonts/.gitkeep)  
  - **Details:** `AppTypography` sets `fontFamily = 'Barlow'`, but `assets/fonts/` contains only `.gitkeep` and `pubspec.yaml` declares no `fonts:` section. Until Barlow `.ttf` files are bundled and registered in `pubspec.yaml`, Android falls back to the system default sans-serif (`Roboto`).

- **`M-03`: `flutter doctor` Reports Missing Android `cmdline-tools` & Unknown License Status**  
  - **Evidence:** `flutter doctor -v` output (`cmdline-tools component is missing`, `Android license status unknown`).  
  - **Details:** Although Gradle downloaded/accepted licenses for NDK `28.2.13676358`, Platforms `35`/`36`, and CMake `3.22.1` and built `app-debug.apk` cleanly, `flutter doctor --android-licenses` cannot run cleanly without Android SDK Command-line Tools installed.

- **`M-04`: Key Failure & Concurrency Paths Remain Untested**  
  - **Evidence:** [api_schemas_and_error_handling_test.dart](../../test/core/api_schemas_and_error_handling_test.dart#L202-L300), [app_initialization_and_router_test.dart](../../test/app/app_initialization_and_router_test.dart#L63-L135)  
  - **Details:** Untested paths include: (a) concurrent `401` requests flowing end-to-end through `ApiClient.onError` -> `AuthTokenRefresher` -> `_dio.fetch`; (b) refresh timeout vs `401` failure inside `ApiClient.onError`; (c) `CancelToken` cancellation (`CancelledException`) and `ConfigurationException` (empty `apiBaseUrl`); (d) `403`/`409`/`429` mapped via `ApiClient.request`; (e) `LoginScreen` form validation error states; and (f) `GoRouter` direct role-mismatch redirects (e.g. Cashier visiting `/owner-dashboard`).

### Low

- **`L-01`: `TokenData.isExpiredAt()` Is Unused** — [auth_models.dart](../../lib/features/authentication/domain/auth_models.dart#L57-L59). Proactive pre-request refresh using `expiresAt` (15-min TTL) is not yet wired into `ApiClient`.
- **`L-02`: Corrupt Token JSON Throws `StorageException` Instead of Clearing** — [secure_storage_service.dart](../../lib/core/security/secure_storage_service.dart#L33-L42). If stored JSON is malformed/corrupt, `readTokens()` throws `StorageException` repeatedly unless caller clears storage.

---

## 4. OpenAPI Schema Alignment Matrix

| Model / Component | Source Reference | Field / Behavior | Alignment Classification |
|---|---|---|---|
| `ResponseMeta` | [api_envelopes.dart](../../lib/shared/models/api_envelopes.dart#L2-L20) | `request_id`, `server_time` | **Explicitly documented** |
| `ApiError` / `ErrorEnvelope` | [api_envelopes.dart](../../lib/shared/models/api_envelopes.dart#L23-L110) | `success: false`, `error.code`, `error.message`, `error.fields`, `meta` | **Explicitly documented** |
| `SuccessEnvelope` | [api_envelopes.dart](../../lib/shared/models/api_envelopes.dart#L58-L84) | `success: true`, `data`, `meta` | **Explicitly documented** |
| `PaginationMeta` / `PaginatedListData` | [api_envelopes.dart](../../lib/shared/models/api_envelopes.dart#L113-L176) | `items`, `pagination` (`page`, `per_page`, `total`, `total_pages`) | **Explicitly documented** |
| `HealthData` | [api_envelopes.dart](../../lib/shared/models/api_envelopes.dart#L179-L199) | `service`, `version`, `database` | **Explicitly documented** |
| `LoginRequest` | [auth_models.dart](../../lib/features/authentication/domain/auth_models.dart#L2-L32) | `phone`, `password`, `device_id`, `platform` (`'android'` default), `app_version`, `os_version`, `device_name` | **Explicitly documented** |
| `RefreshRequest` | [auth_models.dart](../../lib/features/authentication/domain/auth_models.dart#L35-L43) | `refresh_token` | **Explicitly documented** |
| `TokenData` | [auth_models.dart](../../lib/features/authentication/domain/auth_models.dart#L46-L88) | `access_token`, `refresh_token`, `expires_at` (`isExpiredAt` 30s skew helper) | **Explicitly documented** (`isExpiredAt` skew: **Inferred**) |
| `StoreSummary` | [auth_models.dart](../../lib/features/authentication/domain/auth_models.dart#L91-L118) | `id`, `name`, `extra` (`additionalProperties: true`) | **Explicitly documented** |
| `UserContext` / `AuthData` | [auth_models.dart](../../lib/features/authentication/domain/auth_models.dart#L121-L201) | `user`, `business`, `permissions`, `stores`, `active_store_id` (inner `user`/`business`/`permissions[]` keys untyped) | **Explicitly documented** (inner keys **Not yet documented**) |
| `ApiClient` Headers | [dio_client.dart](../../lib/core/network/dio_client.dart#L78-L91) | `Authorization`, `Idempotency-Key`, `X-App-Variant` | **Explicitly documented** (`X-App-Variant` login-only; `X-Request-Id` **Inferred / Not yet documented**) |
| `AppConfig` Staging URL | [app_config.dart](../../lib/core/config/app_config.dart#L18-L80) | Production `https://ewarrant.co.tz/api/v1`; staging unset (`''`) | Production **Explicitly documented**; Staging **Not yet documented** |

---

## 5. Commands Executed & Actual Verification Results

| Command | Result | Exact Details |
|---|---|---|
| `git status -uall` / `git diff --check` | **Passed** | Clean working tree before creating this report; `0` whitespace/conflict errors. |
| `flutter analyze` | **Passed (`0 issues`)** | Ran in `1.5s` across `lib/` and `test/`. |
| `flutter test -r expanded` | **Passed (`20 / 20`)** | `5` in `app_initialization_and_router_test.dart`, `5` in `shared_widgets_test.dart`, `7` in `api_schemas_and_error_handling_test.dart`, `3` in `secure_storage_and_connectivity_test.dart`. **20 vs 21 reconciliation:** `test/` contains exactly **20** `test`/`testWidgets` definitions (the 1 boilerplate `test/widget_test.dart` was deleted in `68e6c09`; `flutter-foundation-report.md` accurately reported `20 / 20`). |
| `flutter doctor -v` | **1 Toolchain Warning** | Flutter `3.50.3` / Dart `3.14.3` OK; Android toolchain warns `cmdline-tools component is missing` and `Android license status unknown`. |
| `flutter build apk --debug` | **Passed (`EXIT=0`)** | `Running Gradle task 'assembleDebug'... 17.7s`; `Built build\app\outputs\flutter-apk\app-debug.apk` (`170,596,253` bytes). |

---

## 6. Android Build, UI, Assets & Mock Data Verification

- **Android Build Config ([build.gradle.kts](../../android/app/build.gradle.kts#L8-L45), [settings.gradle.kts](../../android/settings.gradle.kts#L21-L24), [gradle-wrapper.properties](../../android/gradle/wrapper/gradle-wrapper.properties#L5)):** Provisional `applicationId = "com.example.ewarrant_mobile"` (not altered), debug `applicationIdSuffix = ".debug"`, `versionNameSuffix = "-debug"`, AGP `9.3.1`, Kotlin `2.4.20`, Gradle `9.5.0`, Java 17 target, `INTERNET` + `ACCESS_NETWORK_STATE` + `usesCleartextTraffic="false"` in `AndroidManifest.xml`.
- **UI & Mock Data Verification:**
  - [splash_screen.dart](../../lib/features/authentication/presentation/splash_screen.dart) & [login_screen.dart](../../lib/features/authentication/presentation/login_screen.dart) use `#1E3675` / `#F8D800` Material 3 branding, single-flight loading button, error notice banner, and clearly gated mock preview actions (`Foundation Preview (Mock Shell Only)`).
  - [owner_dashboard_shell.dart](../../lib/features/dashboard/presentation/owner_dashboard_shell.dart#L128-L189) & [cashier_dashboard_shell.dart](../../lib/features/dashboard/presentation/cashier_dashboard_shell.dart#L114-L157) label every card and banner explicitly as `(Mock)` / `MOCK DATA — FOUNDATION PREVIEW`, so no mock data is represented as live business information.

---

## 7. Outstanding Client Dependencies (Before Production Auth Integration)

1. Sample JSON payloads for `Context.user`, `Context.business`, `Context.permissions[]`, `ListData.items[]`, and `error.code` taxonomy (`401`/`403`).
2. Refresh token TTL, revocation/reuse error codes, opaque vs JWT confirmation, and `X-App-Variant` usage policy.
3. Provisioned staging API base URL + isolated Owner/Cashier test credentials.
4. Official release Android `applicationId`, official `Barlow` `.ttf` font files, and Google Play Billing policy decision.
