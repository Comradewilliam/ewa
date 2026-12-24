# TASK 006I — Production UX Polish, Live `/context` Hydration & Hardened In-App WebView Portal

- **Project:** eWarrant Native Android Application (`ewarrant_mobile`)
- **Official Package ID:** `tz.co.ewarrant.mobile` (Debug: `tz.co.ewarrant.mobile.debug`)
- **App Label:** `eWarrant`
- **Version:** `1.0.0+1`
- **Branch:** `feature/task-006i-production-ux-and-inapp-portal` (branched from `feature/task-006h-android-release-readiness` @ `9ffb94f`)
- **Date:** `2026-12-24`

---

## 1. Summary of Changes

### 1.1 Critical Live-Auth Fix — Immediate `GET /context` Hydration After Login
- **`AuthController.submitLoginAttempt()` (`lib/features/authentication/presentation/auth_controller.dart`):**
  - Immediately after `refresher.establishSessionTokens(authData.tokens)`, calls `repository.fetchContext()` (`GET /api/v1/context`) to hydrate the authoritative `UserContext` (`business['name']`, full `permissions[]`, `stores[]`, and `active_store_id`).
  - Enforces fail-closed role verification if `/context` returns an unrecognized role, invalidates the session on `401 UnauthorizedException`, and falls back gracefully to `authData.context` only when `/context` fails transiently (e.g., momentary timeout).
- **`UserContext.fromJson()` (`lib/features/authentication/domain/auth_models.dart`):**
  - Added `UserContext.businessName` helper resolving trimmed non-empty `business['name']` / `business['business_name']`.
  - Added fallback support for `json['active_store']` (both positive `int` and nested `Map` with positive `id`) when `json['active_store_id']` is absent or `null`.

### 1.2 Clean Production Login Screen (`lib/features/authentication/presentation/login_screen.dart`)
- Removed the persistent red `Authentication Notice` card and `Dismiss` button; replaced it with a non-layout-shifting **floating `SnackBar` popup** (`SnackBarBehavior.floating`) that auto-dismisses after **3.5 seconds** and clears immediately whenever the user edits phone/password inputs (`EwTextField.onChanged`) or submits again.
- Removed `"· Production"` from the top branding header so it displays `eWarrant` and `Electronic Warrants Management System`.
- Removed the internal developer footer card (`"Role routing, store scope, and permissions are loaded directly from the eWarrant server after sign in."`).

### 1.3 Clean Production Home Dashboards (`owner_home_view.dart`, `cashier_home_view.dart`, `owner_dashboard_shell.dart`, `cashier_dashboard_shell.dart`)
- Deleted `lib/features/dashboard/presentation/authenticated_context_summary.dart` and removed all developer/audit cards from both `OwnerHomeView` and `CashierHomeView` (no `"Authenticated via Official eWarrant API..."` banner, no `"Account & Business Context"` table, no `"Allowed Stores"` / `"Permissions"` debug cards, and no `"Refresh /context"` / `"Verify /me"` buttons).
- Updated `FoundationUserRole.displayLabel`, `OwnerDashboardShell`, `CashierDashboardShell`, `OwnerHomeView`, and `CashierHomeView` to display the real `context.business['name']` and concise role labels (`Owner` / `Cashier`).
- Replaced the permanent yellow `"Out of Document Credits"` and blue `"Stock Dashboard Locked"` warning blocks on `OwnerHomeView` with:
  - A once-per-session/refresh (~4 seconds) floating `SnackBar` popup (`outOfCreditsNoticeShownProvider`) when `dashboard.isOutOfDocumentCredits == true`.
  - Concise `Stock Value` KPI subtitles (`Available` / `Not activated`).
- Added a 1-tap **2x2 Quick Actions** grid (`Issue Warrant`, `Quick Sale`, `Create Invoice`, `Customers`) directly on `OwnerHomeView`.

### 1.4 Hardened In-App WebView Portal (`in_app_portal_screen.dart`, `web_session_models.dart`, `web_session_providers.dart`)
- Added official `webview_flutter: ^4.14.1` to `pubspec.yaml` and added WebView/AndroidX WebKit keep rules to `android/app/proguard-rules.pro`.
- Created `InAppPortalScreen` (`lib/features/web_session/presentation/in_app_portal_screen.dart`) wrapped in eWarrant's Navy `AppBar` (module title, Back button, Refresh button, and slim `LinearProgressIndicator` loading bar).
- **Security Invariants Preserved & Hardened:**
  - Initial handoff URI remains strictly validated by `WebSessionUrlValidator.validateUri` (`https://ewarrant.co.tz/mobile-auth.php?code=...`) with zero raw URL/code logging.
  - `NavigationDelegate` enforces `InAppPortalScreen.evaluateNavigationUrl` / `WebSessionUrlValidator.isAllowedPortalNavigationUrl`, permitting navigation **only** to `https://ewarrant.co.tz` (default port `443`, empty `userInfo`) and blocking HTTP downgrades, subdomains, external hosts, `javascript:`, `file:`, and `data:` URIs.
  - Added injectable `inAppPortalPresenterProvider`, `inAppPortalSurfaceBuilderProvider`, and `InAppPortalHandoffService` so unit and widget tests execute deterministically without platform WebView channels.
- Wired `"View / Export Certificate"` in `WarrantsDirectoryView` and `CreateWarrantScreen` directly to `InAppPortalScreen`.

### 1.5 Clean Unified Module Hub (`lib/features/web_session/presentation/owner_module_hub_view.dart`)
- Removed all `NATIVE` badges, `LOCKED` badges, and duplicate external-browser `↗` icon buttons.
- Unified every row across **Operations**, **Messaging**, and **Manage** around a single clean native layout (`leading icon + title + subtitle + trailing chevron >`).
- Preserved native-first routing across all 14 native screens while opening remaining web-backed modules seamlessly inside `InAppPortalScreen`.
- Preserved **Choice 6A** Google Play Payments Policy compliance (`enableExternalBillingLinks == false` by default): `Credits & History` and `Credit Packages` open native read-only `SubscriptionStatusScreen` with zero external checkout links.

---

## 2. Quality Gate & Build Verification

- **`flutter analyze --no-pub`:** **`0` issues** (`No issues found!`)
- **`flutter test --no-pub`:** **`152 / 152` tests passing**
  - Updated existing auth, router, dashboard, and web-session widget tests to match the production UI and immediate `GET /context` hydration flow.
  - Added **6** new unit and widget tests in `test/features/production_ux_and_inapp_portal_006i_test.dart` covering `GET /context` post-login hydration, transient `/context` fallback, `active_store` (`int` & `Map`) parsing, `LoginScreen` auto-dismissing floating error popup, `OwnerDashboardShell` unified UI + Quick Actions + `InAppPortalScreen` routing, and `NavigationDelegate` origin pinning.
- **`flutter build apk --release --no-pub`:**
  - Verified R8/ProGuard rules (`android/app/proguard-rules.pro`) and `AndroidManifest.xml` (`hardwareAccelerated="true"`, `cleartextTrafficPermitted="false"`) for `webview_flutter_android: 4.14.1`.
  - Local CLI invocation on this workstation (`hp`) reported `[!] No Android SDK found` (`flutter doctor -v`: Android SDK directory `C:\Users\hp\AppData\Local\Android\Sdk` is not installed on this workstation; only Flutter `3.50.3` Dart/test toolchain is installed locally). Run `flutter build apk --release --no-pub` on an Android-SDK-provisioned build host or after installing the Android SDK in Android Studio.
- **Git Hygiene:** Untracked `devtools_options.yaml`, `.widget_preview/`, and `build/` artifacts were strictly excluded from the commit.
