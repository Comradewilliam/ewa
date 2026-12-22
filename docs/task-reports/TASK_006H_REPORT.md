# TASK 006H — Android Release Hardening & Google Play Readiness (Milestone 6)

- **Project:** eWarrant Native Android Application (`ewarrant_mobile`)
- **Official Package ID:** `tz.co.ewarrant.mobile` (Debug: `tz.co.ewarrant.mobile.debug`)
- **App Label:** `eWarrant`
- **Version:** `1.0.0+1`
- **Branch:** `feature/task-006h-android-release-readiness` (branched from `feature/task-006g-reports-notifications-and-remaining-modules` @ `21ee501`)
- **Date:** `2026-12-22`

---

## 1. Summary of Changes

### 1.1 Google Play Payments Policy Compliance (`Choice 6A`)
- Added `enableExternalBillingLinks` to `AppConfig` (`lib/core/config/app_config.dart`), backed by `bool.fromEnvironment('ENABLE_EXTERNAL_BILLING_LINKS', defaultValue: false)` so default Play Store AAB builds comply with Google Play Payments Policy out of the box.
- **`SubscriptionStatusScreen` (`lib/features/credits/presentation/subscription_status_screen.dart`):** Always displays live subscription status, `ends_at`, `features[]`, and credit balances (`Warrant`, `SMS`, `WhatsApp`). When `enableExternalBillingLinks == false`, hides external billing buttons and shows the neutral compliance notice: *"Account plans and credit balances are managed via your business web portal."*
- **`OwnerModuleHubView` (`lib/features/web_session/presentation/owner_module_hub_view.dart`):** When `enableExternalBillingLinks == false`, routes both `subscriptions` and `credits` directly to native read-only `SubscriptionStatusScreen`, hiding external Web Portal buttons and `EXTERNAL BILLING` badges.
- **`StockProductsScreen` (`lib/features/inventory/presentation/stock_products_screen.dart`):** Keeps the locked-stock status banner visible while hiding the external `Unlock` checkout launch button when `enableExternalBillingLinks == false`.

### 1.2 Android Manifest & Network Security Hardening (`android/app/src/main/`)
- Added `android/app/src/main/res/xml/network_security_config.xml` enforcing `cleartextTrafficPermitted="false"` globally (trusting system CAs only) and wired `android:networkSecurityConfig="@xml/network_security_config"`.
- Set `android:allowBackup="false"` and `android:fullBackupContent="false"` in `AndroidManifest.xml` to protect Android Keystore / `FlutterSecureStorage` credentials across device backup/restore.
- Added Android 11+ Chrome Custom Tabs `<queries>` intents (`ACTION_VIEW` + `CATEGORY_BROWSABLE` for `https`, and `android.support.customtabs.action.CustomTabsService`).

### 1.3 Official Package ID, Release Signing & R8/ProGuard (`android/app/`)
- Migrated `namespace` and `applicationId` from `com.example.ewarrant_mobile` to `tz.co.ewarrant.mobile` in `android/app/build.gradle.kts` (preserving `.debug` suffix on `debug`).
- Moved `MainActivity.kt` to `android/app/src/main/kotlin/tz/co/ewarrant/mobile/MainActivity.kt` (`package tz.co.ewarrant.mobile`) and removed `android/app/src/main/kotlin/com/`. Verified zero stale `com.example.ewarrant_mobile` references in `android/` or `lib/`.
- Configured `android/app/build.gradle.kts` to load release signing credentials from gitignored `android/key.properties` when present, falling back to debug signing only for local unsigned smoke builds with an explicit Gradle `WARNING`.
- Added `android/key.properties.example` and clean ignore rules (`android/key.properties`, `*.jks`, `*.keystore`) in `.gitignore`.
- Enabled R8 minification (`isMinifyEnabled = true`) and resource shrinking (`isShrinkResources = true`) on `buildTypes.release` with `android/app/proguard-rules.pro` keeping Flutter, `flutter_secure_storage`, and `url_launcher`/CustomTabs classes intact.

### 1.4 Release & Handover Documentation
- Added [PLAY_STORE_RELEASE_READINESS.md](../release/PLAY_STORE_RELEASE_READINESS.md) covering keystore generation, `android/key.properties`, client legal checklist, Google Play Data Safety answers, Play Payments compliance (`Choice 6A`), physical-device QA checklist, `v1.0.1` FCM drop-in guide, and the merge plan.

---

## 2. Quality Gate & Real Android Release Build Verification

- **`flutter analyze --no-pub`:** `0` issues (`No issues found!`)
- **`flutter test --no-pub`:** **146/146 tests passing**
  - All **141** prior tests passing (with `live_contracts_and_web_session_006d_test.dart` explicitly passing `enableExternalBillingLinks: true` for the direct-APK confirmation-guard test)
  - Added **5** new unit & widget tests in `test/features/play_store_release_compliance_006h_test.dart` verifying `AppConfig.fromEnvironment()` defaults, Play Store mode (`enableExternalBillingLinks: false`) across `SubscriptionStatusScreen`, `OwnerModuleHubView`, and `StockProductsScreen`, and direct-APK mode (`enableExternalBillingLinks: true`).
- **Release APK Build (`flutter build apk --release --no-pub`):**
  - **PASS** — `build/app/outputs/flutter-apk/app-release.apk` (**53.1 MB** / `55,672,410` bytes), R8 minification & resource shrinking succeeded cleanly.
- **Release AAB Build (`flutter build appbundle --release --no-pub`):**
  - **PASS** — `build/app/outputs/bundle/release/app-release.aab` (**52.9 MB** / `55,460,658` bytes), R8 minification & resource shrinking succeeded cleanly.
- **Git Hygiene:** Untracked `devtools_options.yaml` and `build/` artifacts were excluded from the commit.
