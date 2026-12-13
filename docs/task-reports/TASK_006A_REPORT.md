# Task 006A — Production Authentication Integration Report (Owner & Cashier)

- **Project:** eWarrant Native Android Application (`ewarrant_mobile`)
- **Repository:** `Comradewilliam/ewa`
- **Branch:** `feature/flutter-foundation`
- **Baseline Parent SHA:** `0d9c87a84fb14716db05acb0df337cda7ffdbc22`
- **API Base URL:** `https://ewarrant.co.tz/api/v1`
- **Target Verification Device:** Pixel 7a Android Emulator (`emulator-5554`)
- **Date:** 2026-12-13

---

## 1. Official API Contract Findings

Checked live `https://ewarrant.co.tz/api/v1/openapi` against our inspected copy (`OpenAPI 3.1.0`, `version: 1.0.0`); the specification matched byte-for-byte (`29,506` bytes, zero schema changes):

| Operation | Method & Path | Security / Headers | Request Schema | Response Schema |
|---|---|---|---|---|
| Login | `POST /auth/login` | `security: []`; optional `X-App-Variant` (`ewarrant` \| `sasiws`) | `LoginRequest` (`phone`, `password` min 6; optional `device_id`, `platform`, `app_version`, `os_version`, `device_name`) | `200` `SuccessEnvelope<AuthData>` (`TokenData` + `Context`); `401`, `422` (`error.fields`), `429` (`Retry-After`) |
| Refresh | `POST /auth/refresh` | `security: []` | `RefreshRequest` (`refresh_token`) | `200` `SuccessEnvelope<TokenData>` (rotating refresh token); `401` |
| Logout | `POST /auth/logout` | `bearerAuth` (`Authorization: Bearer <token>`) | Empty body | `200` `SuccessResponse`; `401` |
| Current Me | `GET /me` | `bearerAuth` | None | `200` `SuccessEnvelope<Context>`; `401` |
| Context | `GET /context` | `bearerAuth` | None | `200` `SuccessEnvelope<Context>`; `401` |

Tokens are treated strictly as opaque bearer/refresh strings (never decoded client-side as JWTs).

---

## 2. Implemented Authentication Flow

1. **Configuration ([app_config.dart](../../lib/core/config/app_config.dart)):**
   `AppConfig.fromEnvironment()` now defaults `EWARRANT_ENV` to `'production'` (`https://ewarrant.co.tz/api/v1`), while keeping `AppEnvironment.staging` isolated (`''` unless supplied via `--dart-define=EWARRANT_API_BASE_URL=...`).
2. **Repository & Transport Isolation ([auth_repository.dart](../../lib/features/authentication/data/auth_repository.dart), [core_providers.dart](../../lib/core/config/core_providers.dart)):**
   - Added `AuthRepository` / `ApiAuthRepository` implementing `login()`, `fetchContext()`, `fetchMe()`, and `logoutRemote()`.
   - `login()`, `fetchContext()`, and `fetchMe()` execute through the hardened `ApiClient` (strict destination/origin `/api/v1` checks, redirect blocking, `X-App-Variant` on login only, and serialized refresh on `401`).
   - Added `DioAuthLogoutExecutor` wired via `authRemoteLogoutExecutorProvider` to execute `POST /auth/logout` with a captured session credential independently of `ApiClient`'s invalidated-session interceptor, with redirects disabled and zero `401` retry recursion.
3. **Device Identity ([secure_storage_service.dart](../../lib/core/security/secure_storage_service.dart)):**
   Added `DeviceIdentityStorage` implemented by `FlutterSecureStorageAdapter` to persist a non-PII installation UUID (`ewarrant_v1_device_id`) cleanly without modifying the core 3-method `SecureStorageService` contract.
4. **Session Restoration, Login & Logout ([auth_controller.dart](../../lib/features/authentication/presentation/auth_controller.dart), [auth_models.dart](../../lib/features/authentication/domain/auth_models.dart)):**
   - `submitLoginAttempt()` guards against duplicate submissions (`state.isLoading`), validates `phone` and `password.length >= 6`, sends `LoginRequest`, maps backend errors (`401`, `422` `fields`, `429` `Retry-After`, network/timeout/configuration), checks conservative backend role resolution (`business_owner`/`owner` -> Owner shell; `cashier`/`employee` -> Cashier shell; missing/unrecognized -> `AuthFailureKind.configuration` refusal), and persists tokens atomically via `AuthTokenRefresher.establishSessionTokens()`.
   - `refreshSessionContext()` enables read-only `/context` and `/me` verification from authenticated dashboards without mutating business data.
   - `logout()` captures the active `accessToken`, immediately calls `invalidateSession()` and transitions out of `AuthStatus.authenticated`, deletes local stored tokens, transitions UI immediately out of loading once local storage settles, runs best-effort isolated `POST /auth/logout`, preserves newer logins against delayed logout races, and surfaces local storage deletion failure via `AuthFailureKind.storage` without permitting stale token reuse.
5. **UI Updates ([splash_screen.dart](../../lib/features/authentication/presentation/splash_screen.dart), [login_screen.dart](../../lib/features/authentication/presentation/login_screen.dart), [authenticated_context_summary.dart](../../lib/features/dashboard/presentation/authenticated_context_summary.dart), [owner_dashboard_shell.dart](../../lib/features/dashboard/presentation/owner_dashboard_shell.dart), [cashier_dashboard_shell.dart](../../lib/features/dashboard/presentation/cashier_dashboard_shell.dart)):**
   - Removed all mock preview login buttons from `LoginScreen` and mock KPI placeholders from `OwnerDashboardShell` and `CashierDashboardShell`.
   - Connected both shells cleanly to `AuthenticatedContextSummary` displaying backend `Context` (`user`, `business`, `stores`, `active_store_id`, `permissions[]`) plus read-only `Refresh /context` and `Verify /me` verification buttons.

---

## 3. Files Changed & Created

- Modified [app_config.dart](../../lib/core/config/app_config.dart)
- Modified [core_providers.dart](../../lib/core/config/core_providers.dart)
- Modified [auth_token_refresher.dart](../../lib/core/network/auth_token_refresher.dart)
- Modified [secure_storage_service.dart](../../lib/core/security/secure_storage_service.dart)
- Created [auth_repository.dart](../../lib/features/authentication/data/auth_repository.dart)
- Modified [auth_models.dart](../../lib/features/authentication/domain/auth_models.dart)
- Modified [auth_state.dart](../../lib/features/authentication/domain/auth_state.dart)
- Modified [auth_controller.dart](../../lib/features/authentication/presentation/auth_controller.dart)
- Modified [login_screen.dart](../../lib/features/authentication/presentation/login_screen.dart)
- Modified [splash_screen.dart](../../lib/features/authentication/presentation/splash_screen.dart)
- Created [authenticated_context_summary.dart](../../lib/features/dashboard/presentation/authenticated_context_summary.dart)
- Modified [owner_dashboard_shell.dart](../../lib/features/dashboard/presentation/owner_dashboard_shell.dart)
- Modified [cashier_dashboard_shell.dart](../../lib/features/dashboard/presentation/cashier_dashboard_shell.dart)
- Modified [app_initialization_and_router_test.dart](../../test/app/app_initialization_and_router_test.dart)
- Created [production_auth_006a_test.dart](../../test/core/production_auth_006a_test.dart)
- Created `docs/task-reports/TASK_006A_REPORT.md`

---

## 4. Security Considerations

- All Tasks 005A–005D guarantees remain active: origin/`/api/v1` destination enforcement, `followRedirects: false` + `maxRedirects: 0` on all `Dio` clients (`ApiClient`, `DioAuthRefreshExecutor`, `DioAuthLogoutExecutor`), single-flight refresh rotation, generation-fenced logout synchronization, and `InMemorySessionState.invalidated` protection blocking stale token reuse if `clearTokens()` fails.
- No client credentials, `.env` secrets, HAR files, or production tokens exist in code, tests, or Git.
- `AppLogger` redacts bearer tokens, passwords, phone numbers, and secret fields; test coverage explicitly verifies sensitive strings never appear in emitted logs.
- No business write operations (`POST /warrants`, `/stock/receipts`, `/sales`, `/invoices`, `PUT /context/store`, SMS, credits) were wired or executed.

---

## 5. Automated Test, Build & Emulator Verification

| Command | Exit Status | Exact Observed Result |
|---|---|---|
| `flutter pub get` | `0` | Dependencies resolved cleanly (`Got dependencies!`) |
| `flutter analyze` | `0` | `No issues found! (ran in 4.0s)` |
| `flutter test -r expanded` | `0` | `00:13 +77: All tests passed!` (all mocked transport / provider tests across all test files; **zero live production credentials used**) |
| `flutter build apk --debug` | `0` | `Running Gradle task 'assembleDebug'... 95.6s` / `Built build\app\outputs\flutter-apk\app-debug.apk` |
| `git diff --check` | `0` | Zero whitespace or conflict-marker issues |
| `flutter run -d emulator-5554 --no-pub` | Running | Launched `com.example.ewarrant_mobile.debug/com.example.ewarrant_mobile.MainActivity` on `Pixel_7a` (`emulator-5554`); verified Login screen visual rendering & zero layout overflow via ADB screenshot |

**Automated vs. Live Distinction:** All **77** automated tests use stub/mock HTTP adapters and fake storage. Live production login (`Owner` and `Cashier`), live `/me`, `/context`, token refresh, and live logout have **not** been executed automatically and await manual credential entry by the developer on the Pixel 7a emulator.

---

## 6. Unresolved API Documentation Gaps

The official OpenAPI specification (`v1.0.0`) still does not enumerate:
1. Exact field names inside `Context.user` and `Context.business`, nor an enum of backend role strings (implementation checks documented-convention `role` values `'business_owner'`/`'owner'` and `'cashier'`/`'employee'`, and rejects unmapped roles safely without granting access).
2. Exact machine-readable strings in `Context.permissions[]`.
3. Specific `error.code` catalog separating `403` permission vs entitlement vs store-scope denials.
4. Refresh-token TTL duration and whether `X-App-Variant` is strictly enforced on non-login endpoints.

---

## 7. Manual Production Smoke-Test Instructions (Pixel 7a Emulator)

`ewarrant_mobile` is already built and installed on `emulator-5554` (`Pixel_7a`). Using dedicated client accounts manually on the emulator (read-only operations only):

1. **Owner Account Smoke Test:**
   - Enter the Owner phone number and password on the Login screen and tap **Login**.
   - Verify loading state appears, navigation routes to **Owner Dashboard**, and backend business name, stores, and `Context.permissions` render accurately.
   - Tap **Verify /me** and **Refresh /context**; confirm `GET /me verified` and `GET /context verified` succeed.
   - Terminate and relaunch the app; confirm session restoration lands directly on **Owner Dashboard** without brief flash or re-login.
   - Tap **Logout**; confirm navigation returns to Login and relaunching stays unauthenticated.
2. **Cashier Account Smoke Test:**
   - Sign in with the Cashier phone number and password.
   - Confirm routing lands strictly on **Cashier Dashboard** scoped to assigned store(s) and backend permissions.
   - Verify **Refresh /context**, **Verify /me**, restart session restoration, and **Logout**.
3. **Live Restrictions (Mandatory):**
   - Do **not** create/edit/delete warrants, customers, stock, sales, or invoices; do **not** call `PUT /context/store`, purchase credits, or send SMS/WhatsApp messages.
   - If the backend returns a `user.role` field structure different from `user['role']` (`business_owner`/`owner`/`cashier`/`employee`), capture the sanitized schema shape (without tokens/passwords) so `_resolveRole()` can be refined safely.
