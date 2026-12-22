# Google Play Release Readiness & Handover Guide — `eWarrant` Android (`v1.0.0+1`)

- **Application Name:** `eWarrant`
- **Official Android Package ID:** `tz.co.ewarrant.mobile` (Debug: `tz.co.ewarrant.mobile.debug`)
- **Version:** `1.0.0+1`
- **Production API Origin:** `https://ewarrant.co.tz/api/v1` (HTTPS-only; cleartext blocked via `network_security_config.xml`)
- **Play Payments Policy Mode:** `ENABLE_EXTERNAL_BILLING_LINKS=false` (default — Reader/Companion pattern)

---

## 1. Upload Keystore Generation & Release Signing (`android/key.properties`)

> [!CAUTION]
> **NEVER** commit `android/key.properties`, `*.jks`, or `*.keystore` to Git. All three are gitignored. Back up the upload keystore and its passwords in the organization's password manager / encrypted vault.

1. **Generate the upload keystore** (run once on the release machine):
   ```bash
   keytool -genkey -v -keystore upload-keystore.jks \
     -storetype JKS \
     -keyalg RSA -keysize 2048 -validity 10000 \
     -alias upload
   ```
2. **Create `android/key.properties`** by copying `android/key.properties.example`:
   ```properties
   storePassword=<YOUR_KEYSTORE_PASSWORD>
   keyPassword=<YOUR_KEY_PASSWORD>
   keyAlias=upload
   storeFile=../upload-keystore.jks
   ```
3. **Build signed Google Play AAB (default Play-compliant mode):**
   ```bash
   flutter build appbundle --release
   ```
   Output: `build/app/outputs/bundle/release/app-release.aab`
4. **Optional — Build direct sideload APK with external web-portal billing links enabled** *(never upload this variant to Google Play)*:
   ```bash
   flutter build apk --release --dart-define=ENABLE_EXTERNAL_BILLING_LINKS=true
   ```

---

## 2. Client Legal & Store Listing Checklist (`ewarrant.co.tz`)

Before submitting to Google Play Console Production / Internal Testing:
- [ ] **Privacy Policy URL** live on `https://ewarrant.co.tz/privacy-policy` (covering phone number, name, device ID, warranty/invoice records, and HTTPS encryption).
- [ ] **Account Deletion URL** live on `https://ewarrant.co.tz/account-deletion` (required by Google Play for apps supporting user accounts).
- [ ] **Support Email** active and monitored (e.g., `support@ewarrant.co.tz`).
- [ ] **Play Reviewer Demo Account** prepared with valid non-destructive credentials entered strictly in Google Play Console → *App Content → App Access* (never committed to Git).
- [ ] **Store Graphics:** App icon (512×512 PNG), Feature Graphic (1024×500 PNG), and phone screenshots covering Owner Home, Warrants Directory, Create Warrant, and Operations Hub.

---

## 3. Google Play Data Safety Form Answers

| Data Category | Collected? | Shared with Third Parties? | Purpose | Encrypted in Transit? |
|---|---|---|---|---|
| **Personal Info — Name** | Yes | No | App functionality, Account management | Yes (HTTPS / TLS) |
| **Personal Info — Phone Number** | Yes | No | Authentication, Warranty & SMS/WhatsApp notices | Yes (HTTPS / TLS) |
| **App Info & Performance — Device ID** | Yes (app-scoped UUID) | No | Session security & token rotation | Yes (HTTPS / TLS) |
| **Advertising ID / Ad SDKs** | **No** | **No** | Zero ad SDKs or third-party trackers included | N/A |

- **Local Credential Security:** Tokens are stored in Android Keystore via `flutter_secure_storage` with `android:allowBackup="false"` and `android:fullBackupContent="false"` to prevent Keystore backup corruption on device restore.

---

## 4. Google Play Payments Policy Compliance (`Choice 6A`)

- Default Play Store builds compile with `ENABLE_EXTERNAL_BILLING_LINKS=false` (`AppConfig.fromEnvironment()`):
  - **Subscription & Credit Balances** remain 100% readable natively (`SubscriptionStatusScreen`, `OwnerHomeView`).
  - All external checkout/top-up launch links (`credits`, `subscriptions`, and Stock Dashboard `Unlock` portal link) are hidden in Play Store builds.
  - A neutral informational notice is shown: *"Account plans and credit balances are managed via your business web portal."*
- Direct non-Play APK builds may opt into confirmation-guarded web-portal billing links via `--dart-define=ENABLE_EXTERNAL_BILLING_LINKS=true`.

---

## 5. Physical-Device QA Checklist (Zero Credentials in Repo)

Run against production (`https://ewarrant.co.tz/api/v1`) using the client's ready Owner, Cashier, and Play-Reviewer Demo accounts:
1. **Authentication & Cold Start:**
   - [ ] Sign in as Owner -> verify live KPIs, Credit Balances, and Warrants list load cleanly.
   - [ ] Force-close and relaunch -> verify fail-closed session restore lands on Owner Home without re-login.
   - [ ] Sign out -> verify immediate redirect to Login and no stale session access on relaunch.
2. **Play Compliance Check:**
   - [ ] Open `Manage -> Credits & History` and `Manage -> Credit Packages` -> confirm native read-only `SubscriptionStatusScreen` opens with neutral compliance note and **zero** external checkout buttons.
   - [ ] Open `Operations -> Stock Catalog` (on locked account) -> confirm locked banner shows with **no** external `Unlock` checkout button.
3. **Owner 40-Module Hub & Custom Tabs:**
   - [ ] Open a native module (`Customers Directory`, `Sales`, `Invoices`, `Warrant Reports`, `Notifications`) -> verify clean native rendering.
   - [ ] Tap **Open in Web Portal** on a non-billing module (e.g., `Profile` or `View / Export in Web Portal` on a warrant) -> verify Android Chrome Custom Tabs launches `https://ewarrant.co.tz/mobile-auth.php?...` cleanly on Android 11+.
4. **Cashier RBAC & Financial Redaction:**
   - [ ] Sign in as Cashier -> verify `stock_value`, `total_sales`, `buying_price`, `purchase_price`, and `profit` are never visible anywhere.
   - [ ] Verify `403 Forbidden` on any restricted tab shows a clean lock notice without logging the Cashier out.
   - [ ] Verify `+ Issue Warrant` FAB appears ONLY when `create_warrant` is in `Context.permissions`.
5. **Single-Location vs Multi-Store:**
   - [ ] On single-location account (`stores.length <= 1`), verify Store Switcher icon is hidden.
   - [ ] On multi-store account (`stores.length > 1`), verify switching branch refreshes Dashboard, Warrants, and Customers.

---

## 6. `v1.0.1` Firebase Cloud Messaging (FCM) Drop-In Guide

`v1.0.0` ships with live In-App Notifications (`GET /notifications`) and `UnprovisionedPushTokenProvider` (zero Firebase secrets). To enable push notifications in `v1.0.1`:
1. Create a Firebase project for package `tz.co.ewarrant.mobile` and download `google-services.json` into `android/app/google-services.json` (gitignored if private, or managed per release pipeline).
2. Add `firebase_core` and `firebase_messaging` to `pubspec.yaml` and the Google Services Gradle plugin to `android/settings.gradle.kts` & `android/app/build.gradle.kts`.
3. Implement `FcmPushTokenProvider implements PushTokenProvider` returning `FirebaseMessaging.instance.getToken()` and override `pushTokenProvider` in `lib/features/notifications/presentation/notifications_controller.dart`.
4. `ApiNotificationRepository.registerPushToken` (`POST /api/v1/devices/push-token`) and `NotificationsScreen`'s toggle switch are already wired and tested.

---

## 7. Clean Merge Plan

1. Lead Engineer reviews & approves `feature/task-006h-android-release-readiness` (which linearly includes `006C` -> `006D` -> `006E` -> `006F` -> `006G` -> `006H`).
2. Fast-forward / merge `feature/task-006h-android-release-readiness` into `feature/flutter-foundation`.
3. Open release PR from `feature/flutter-foundation` -> `main`, tag `v1.0.0+1`, and upload the signed `app-release.aab` to Google Play Console Internal Testing track.
