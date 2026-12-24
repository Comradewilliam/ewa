# TASK 006J — Category Drill-Down Hub & In-App QR Code Verification Scanner

- **Project:** eWarrant Native Android Application (`ewarrant_mobile`)
- **Official Package ID:** `tz.co.ewarrant.mobile` (Debug: `tz.co.ewarrant.mobile.debug`)
- **App Label:** `eWarrant`
- **Version:** `1.0.0+1`
- **Branch:** `feature/task-006j-category-hub-and-qr-scanner` (branched from `feature/task-006i-production-ux-and-inapp-portal` @ `c00ebfd` / `cd648e4`)
- **Date:** `2026-12-24`

---

## 1. Summary of Changes

### 1.1 Category Cards -> Drill-Down Navigation (`owner_module_hub_view.dart`, `owner_category_modules_screen.dart`)
- **`WebSessionHubTab.operations` & `WebSessionHubTab.manage`:**
  - When the search field is **empty**, `OwnerModuleHubView` renders scannable **Category Cards** (each displaying category icon, category title such as `Inventory & Stock`, `Sales & Invoices`, `Customers`, `Warrants`, `Finance`, tool count badge e.g. `7 tools` / `3 tools`, concise summary subtitle, and trailing chevron `>`).
  - Tapping a category card pushes `OwnerCategoryModulesScreen` (`lib/features/web_session/presentation/owner_category_modules_screen.dart`) with eWarrant's Navy `AppBar`, Back button, and **only** the unified module tiles belonging to that category—routing all 14 native screens directly, opening remaining web-backed modules inside `InAppPortalScreen`, and preserving **Choice 6A** Google Play Payments Policy compliance (`enableExternalBillingLinks == false` default).
  - When the user types in the search bar on `Operations` or `Manage`, `OwnerModuleHubView` immediately bypasses category cards and displays matching module rows directly across all categories in that tab.
- **`WebSessionHubTab.messaging`:**
  - Keeps the compact direct module list (5 modules total) so everything fits immediately on one screen without an extra tap.

### 1.2 In-App QR Code Verification Scanner (`lib/features/qr_scanner/`)
- **Dependencies, Manifest & R8/ProGuard:**
  - Added official `mobile_scanner: ^7.5.1` (CameraX + MLKit Barcode Scanning) to `pubspec.yaml`.
  - Updated `android/app/src/main/AndroidManifest.xml` with `<uses-permission android:name="android.permission.CAMERA" />` and `<uses-feature android:name="android.hardware.camera" android:required="false" />`.
  - Added `dev.steenbakker.mobile_scanner`, `com.google.mlkit`, and `com.google.barhopper` R8 keep rules to `android/app/proguard-rules.pro`.
- **Strict Pure-Dart QR Link Validator (`lib/features/qr_scanner/domain/qr_verification_validator.dart`):**
  - Implemented `EwarrantQrValidator.parseVerificationUri(String? raw)` supporting:
    1. Short verification links with or without scheme/`www.` (`ewarrant.co.tz/8556c3f4`, `www.ewarrant.co.tz/8556c3f4`, `http://ewarrant.co.tz/8556c3f4`, `https://ewarrant.co.tz/8556c3f4`) normalized strictly to `https://ewarrant.co.tz/8556c3f4`.
    2. Full verify URLs (`https://ewarrant.co.tz/verify?id=<uuid>` and `/verify.php?code=...` with non-empty `id`, `code`, or `hash` query token) normalized strictly to `https://ewarrant.co.tz/verify...`.
  - Strictly rejects all external hosts, subdomains, non-default ports, `userInfo`, `#fragment`, control characters, `javascript:`, `file:`, `data:`, `tel:`, `mailto:`, `/api/...`, `/mobile-auth.php`, and arbitrary plain text (`returns null`).
- **Public Verification Mode in `InAppPortalScreen` (`in_app_portal_screen.dart`):**
  - Added `InAppPortalScreen.publicVerification({required Uri verificationUri, String title = 'Verify Warrant'})` validating `verificationUri` through `EwarrantQrValidator.parseVerificationUri` and keeping the exact same strict `https://ewarrant.co.tz` `NavigationDelegate` origin lock so live `301` redirects (`https://ewarrant.co.tz/8556c3f4` -> `https://ewarrant.co.tz/verify?id=<uuid>`) open seamlessly inside the app.
- **Scanner Screen & Entry Points (`qr_scanner_screen.dart`, `qr_scanner_providers.dart`):**
  - Built `QrScannerScreen` with Navy `AppBar` (`Scan Warrant QR`), Torch/Flash toggle button, gold-bordered scan frame overlay, and helper caption (`Point camera at an eWarrant QR code`).
  - Enforces a **single-scan lock** (`_hasHandledValidScan`) that stops the camera and navigates via `pushReplacement` into `InAppPortalScreen.publicVerification` once on a valid scan (preventing duplicate screens across camera frame bursts).
  - Displays a 3-second cooldown-throttled floating `SnackBar` (`"This QR code is not a valid eWarrant verification link."`) on invalid QR payloads, and renders `QrScannerErrorView` gracefully when camera permission is denied or hardware is unavailable.
  - Added injectable `qrScannerSurfaceBuilderProvider` for deterministic widget testing without camera hardware channels.
  - Wired 1-tap QR scanner entry buttons into the AppBar of **both** `OwnerDashboardShell` and `CashierDashboardShell` (`tooltip: 'Scan Warrant QR'`) as well as the header bar of `WarrantsDirectoryView` (`tooltip: 'Scan QR'`).

---

## 2. Quality Gate & Real Android Release Build Verification

- **`flutter analyze --no-pub`:** **`0` issues** (`No issues found!`)
- **`flutter test --no-pub`:** **`157 / 157` tests passing**
  - Updated existing `006d`, `006f`, `006h`, and `006i` hub widget tests for the Category Cards -> `OwnerCategoryModulesScreen` drill-down flow (`006g` search-filter test passed directly via the cross-category search bypass).
  - Added **5** new unit and widget tests in `test/features/category_hub_and_qr_scanner_006j_test.dart` covering `EwarrantQrValidator` normalization and hostile-payload rejection, `Operations` & `Manage` Category Cards + `Finance` drill-down + search bypass + direct `Messaging` list, `OwnerDashboardShell` & `CashierDashboardShell` QR AppBar actions, single-fire valid QR routing into `InAppPortalScreen.publicVerification`, invalid QR floating toast, and graceful camera permission denial handling.
- **Release APK Build (`flutter build apk --release --no-pub`):**
  - **PASS** — `build/app/outputs/flutter-apk/app-release.apk` (**70.1 MB** / `73,511,385` bytes); R8 minification, resource shrinking, `webview_flutter_android: 4.14.1`, and `mobile_scanner: 7.5.1` (CameraX + MLKit Barcode Scanning) succeeded cleanly.
- **Git Hygiene:** Untracked `devtools_options.yaml`, `.widget_preview/`, and `build/` artifacts were strictly excluded from the commit.
