# Flutter Foundation & Project Initialization Report

**Project:** eWarrant Native Android Application (`ewarrant_mobile`)  
**Branch:** `feature/flutter-foundation`  
**Date:** 2026-12-12  
**Status:** Foundation Complete — Pending Engineering Lead Review (Full Business Modules, Selcom Payments & `web-session` Handoff Intentionally Excluded)

---

## 1. Pre-Flight & Toolchain Versions

| Component | Verified Output |
|---|---|
| **Flutter SDK** | `3.50.3` (channel `stable`, revision `493b58a7f9`, `2026-12-10`) |
| **Dart SDK** | `3.14.3` (stable, `windows_x64`) |
| **DevTools** | `2.61.0` |
| **Android SDK** | `C:\Users\hp\AppData\Local\Android\Sdk` (Platforms `android-35`, `android-36`, `android-37.0`; Build-Tools `36.0.0`; NDK `28.2.13676358`; CMake `3.22.1`) |
| **Repository Privacy** | Verified private (`https://api.github.com/repos/Comradewilliam/ewa` returned `404` unauthenticated) |
| **Local Spec & Docs** | Verified `docs/engineering/`, `docs/api-audit/`, and external `../ewa-reference/ewarrant-openapi.yaml` |

---

## 2. Dependencies (`pubspec.yaml`)

| Package | Version Constraint | Purpose |
|---|---|---|
| `flutter` / `material_ui` | SDK / `^1.1.0` | Material 3 UI (`flutter/material.dart` deprecated after `v3.47.0` in favor of `package:material_ui/material_ui.dart`) |
| `flutter_riverpod` | `^3.5.0` | State management & dependency injection (`Notifier` / `Provider` / `StreamProvider`) |
| `dio` | `^5.11.1` | HTTP client, interceptors, timeouts, and `CancelToken` support |
| `go_router` | `^18.2.0` | Declarative routing and auth/role redirect guards |
| `flutter_secure_storage` | `^11.2.0` | Encrypted Android credential storage |
| `connectivity_plus` | `^7.3.2` | Network interface detection (`Wi-Fi`/`cellular`/`none`) paired with API reachability tracking |
| `cupertino_icons` | `^1.0.8` | Standard Flutter template icon set |
| `flutter_test` / `flutter_lints` | SDK / `^6.0.0` | Unit/widget testing and static analysis |

---

## 3. Directory Structure (Aligned to Project Skeleton)

```text
ewa/
├── android/                            # Gradle wrapper retained; provisional com.example.ewarrant_mobile
├── assets/
│   ├── fonts/                          # .gitkeep (Barlow font assets pending bundle)
│   ├── icons/                          # .gitkeep
│   └── images/                         # .gitkeep
├── docs/                               # Preserved engineering, discovery & API audit docs
├── integration_test/                   # .gitkeep (staging E2E tests gated on staging URL)
├── lib/
│   ├── main.dart                       # ProviderScope bootstrap
│   ├── app/
│   │   └── app.dart                    # EwarrantApp (MaterialApp.router + global connectivity banner)
│   ├── core/
│   │   ├── config/                     # AppEnvironment, AppConfig (--dart-define), core_providers.dart
│   │   ├── errors/                     # AppException sealed hierarchy, ErrorMapper
│   │   ├── network/                    # ApiClient (Dio), ConnectivityMonitor, AuthTokenRefresher, IdempotencyKeyGenerator
│   │   ├── routing/                    # AppRoutes, GoRouter auth/role redirect logic
│   │   ├── security/                   # SecureStorageService (atomic rotation), AppLogger (PII/token redaction)
│   │   └── theme/                      # AppColors (#1E3675 / #F8D800), AppTypography (Barlow), AppTheme (M3)
│   ├── shared/
│   │   ├── models/                     # SuccessEnvelope, ErrorEnvelope, ResponseMeta, PaginatedListData, HealthData
│   │   └── widgets/                    # EwPrimaryButton, EwSecondaryButton, EwTextField, EwCard, EwKpiCard, EwDialog, EwLoadingIndicator, EwErrorStateView, EwEmptyStateView, EwConnectivityBanner
│   └── features/
│       ├── authentication/             # OpenAPI-aligned LoginRequest, TokenData, UserContext, AuthData; AuthController; SplashScreen; LoginScreen
│       ├── dashboard/                  # OwnerDashboardShell & CashierDashboardShell (clearly labelled mock data)
│       └── {warrants,customers,inventory,sales,invoices,cashiers,stores,notifications,credits,reports}/  # Structural .gitkeep placeholders only
└── test/
    ├── app/app_initialization_and_router_test.dart
    ├── core/api_schemas_and_error_handling_test.dart
    ├── core/secure_storage_and_connectivity_test.dart
    └── shared/shared_widgets_test.dart
```

---

## 4. Architecture Decisions

1. **Provisional Application ID:** `android/app/build.gradle.kts` retains Flutter's placeholder `applicationId = "com.example.ewarrant_mobile"` (with `.debug` suffix on debug builds) rather than assuming an unconfirmed release package identifier.
2. **Environment Separation:** `AppConfig.fromEnvironment()` separates `development`, `staging`, and `production` via `--dart-define=EWARRANT_ENV`. Staging and development base URLs remain unset (`""`) until the client provisions a staging environment.
3. **OpenAPI-Aligned Envelopes & Auth Models:** `SuccessEnvelope`, `ErrorEnvelope`, `PaginatedListData`, `HealthData`, `LoginRequest`, `RefreshRequest`, `TokenData`, `UserContext`, and `AuthData` follow `ewarrant-openapi.yaml` (`v1.0.0`). Tokens are treated as opaque Bearer strings (not assumed JWTs).
4. **Serialized Refresh Rotation & Atomic Storage:** `AuthTokenRefresher.refreshSerialized()` uses a single-flight `Completer` lock and `SecureStorageService.replaceTokensAtomically()` to prevent concurrent `401` retries from reusing a rotated refresh token.
5. **Non-Idempotent Mutation Safety:** `ApiClient` attaches `Authorization`, `X-Request-Id`, `X-App-Variant`, and UUID v4 `Idempotency-Key` headers, supports `CancelToken`, maps `401`/`403`/`409`/`422`/`429` (`Retry-After`)/timeouts cleanly, and **never** automatically retries `POST` mutations.
6. **Connectivity vs. Backend Reachability:** `ConnectivityMonitor` separates `connectivity_plus` interface state from `BackendReachabilityStatus` updated by real HTTP responses/failures.
7. **Redacted Logging:** `AppLogger` masks `Bearer` tokens, `access_token`, `refresh_token`, `password`, cookies, CSRF headers, and Tanzanian phone numbers.

---

## 5. Initial Screens Implemented

- **`SplashScreen` (`/splash`):** Branded launch screen (`#1E3675` / `#F8D800`) running local connectivity/storage bootstrap before routing.
- **`LoginScreen` (`/login`):** Website-aligned phone + password UI with eye visibility toggle, validation, single-flight loading button, authentication error notice state, placeholder dialogs for undocumented Forgot Password / Register flows, and a clearly marked **Foundation Preview (Mock Shell Only)** switcher.
- **`OwnerDashboardShell` (`/owner-dashboard`):** Mobile-first 5-tab navigation preview (`Home`, `Warrants`, `Operations`, `Messaging`, `Manage`) displaying clearly labelled **`MOCK DATA — FOUNDATION PREVIEW`** KPI cards and placeholder sections.
- **`CashierDashboardShell` (`/cashier-dashboard`):** Scoped 3-tab preview displaying mock assigned branch badge and sample branch KPIs.

---

## 6. Verification Results (Analyzer, Tests & Debug APK Build)

| Check | Outcome | Details |
|---|---|---|
| **`flutter analyze`** | **Passed (`0 issues`)** | Verified clean across `lib/` and `test/`. |
| **`flutter test`** | **Passed (`20 / 20`)** | Covers theme config, Splash -> Login -> Error -> Owner/Cashier mock shells -> Logout, shared widgets (`EwPrimaryButton` loading lock, `EwTextField` toggle, error/empty/connectivity banner), `SuccessEnvelope`/`ErrorEnvelope`/`PaginatedListData`/`AuthData` parsing, `ErrorMapper`, `AppLogger` redaction, `ApiClient` headers & no-POST-retry, `AuthTokenRefresher` concurrency serialization, `FlutterSecureStorageAdapter` atomic replacement, and `ConnectivityMonitor`. |
| **`flutter build apk --debug`** | **Passed (`EXIT=0`, `225.5s`)** | Output: `build/app/outputs/flutter-apk/app-debug.apk` (`170,596,253` bytes). *(First build attempt hit a transient DNS error on `repo.maven.apache.org` while installing NDK/SDK platforms; retry after CMake `3.22.1` install succeeded cleanly.)* |

---

## 7. Known Limitations

1. **`flutter doctor` Android `cmdline-tools` Notice:** `flutter doctor -v` reported `cmdline-tools component is missing` and `Android license status unknown`; Gradle accepted SDK licenses and installed NDK `28.2.13676358`, Platforms `35`/`36`, and CMake `3.22.1` during `assembleDebug`, though installing Android SDK Command-line Tools in Android Studio is still recommended.
2. **Barlow Font Asset:** Typography uses `fontFamily: 'Barlow'` in `AppTypography`; `.ttf` font files are not yet bundled in `assets/fonts/` (fallback sans-serif renders until client-approved font files are added).
3. **Excluded / Deferred Scope:** Production API requests, full business modules, `POST /auth/web-session` handoff, and Selcom / Play Billing payment flows remain excluded pending backend schema completions, staging provisioning, and Google Play policy sign-off.

---

## 8. Git Branches, Commits & Push Status

- **Preserved Branches:** `main` (untouched), `discovery/technical-discovery`, `qa/video-navigation-review`, `qa/independent-live-audit`, `engineering/implementation-blueprint`, `engineering/api-documentation-audit`, `engineering/client-decisions-update`.
- **Active Foundation Branch:** `feature/flutter-foundation`
  - `1f29aff` — `feat(flutter): initialize Android application`
  - `678d482` — `feat(core): establish application architecture`
  - `66468a4` — `feat(ui): add eWarrant design system`
  - `68e6c09` — `feat(core): add networking, initial screens, and foundation tests` (includes `android/gradlew` & `android/gradlew.bat`)
  - `616e807` — `feat(core): align foundation layout with project skeleton`
  - Final commit on `feature/flutter-foundation` adds this report (`docs(engineering): add Flutter foundation report`).
