# Task 006A-R3 — Official eWarrant Asset Discovery, Android Branding & Startup UX Report

- **Project:** eWarrant Native Android Application (`ewarrant_mobile`)
- **Repository:** `Comradewilliam/ewa`
- **Branch:** `feature/flutter-foundation`
- **Baseline Parent Commit SHA:** `1de085bfba12ae996cf6a629694ef7c04dce4cc0`
- **Target Device:** Pixel 7a Android Emulator (`emulator-5554`)
- **Date:** 2026-12-13

---

## 1. Authorized Reference Asset Inventory (`../ewa-reference/`)

All files below were inspected read-only inside the sibling `../ewa-reference/` directory (pixel dimensions, alpha channels, colors, and actual rendered visuals).

### A. Official eWarrant Application Branding
| Relative Source Path | Type | Dimensions | Background & Alpha | Observed Content & Role | Recommended Mobile Use |
|---|---|---|---|---|---|
| `uploads/branding/logo_dark_1780691117.png` | PNG | `256x256` | RGBA (`A0` rounded outer corners; Gold `#F8D800` badge, Navy `#1C3475` `"e"`) | Official rounded-square app badge used in web `dashboard.html` sidebar & `login.html` | **Primary master badge:** adaptive launcher foreground/background source, native splash icon, Flutter splash badge |
| `assets/img/landing_logo_light_1780985779.png` | PNG | `275x80` | RGBA transparent (`A0, 255,255,255` matte) | Pure white `"eWarrant — The Future is Paperless!"` horizontal wordmark | **Dark/Navy backgrounds:** Flutter Navy (`#1E3675` / `#102867`) splash wordmark & future dark app bars |
| `assets/img/landing_logo_dark_1780985851.png` | PNG | `275x80` | RGBA transparent (`A0, 0,0,0` matte; Navy `#1E3675` ink) | Navy `"eWarrant — The Future is Paperless!"` horizontal wordmark | **Light backgrounds:** light cards, verification headers, future print/login light surfaces |
| `uploads/branding/favicon_1779568015.png` (duplicate at `favicons/favicon_1779568015.png`) | PNG | `182x182` | RGBA transparent outer corners; Navy `#1E3675` `"e"` with solid white inner cutout | Collapsed web sidebar & browser favicon | Optional secondary compact mark on light surfaces |
| `assets/icons/icon-192x192.png` (duplicate at `assets/img/splash.png`) | PNG | `192x192` | RGBA circular white field padded inside transparent corners; Navy `"e"` mark | PWA homescreen & Apple startup icon (`manifest.php`) | Not needed separately because `logo_dark_1780691117.png` provides higher resolution (`256x256`) and crisp brand Gold+Navy contrast |
| `assets/icons/icon-152x152.png` | PNG | `152x152` | RGBA circular white field, transparent outer corners; Navy `"e"` | Apple touch icon (`152x152`) | Reference only |
| `icons/icon-144x144.png` | Corrupted text file | N/A | File begins with ASCII Base64 text (`iVBORw0KGgo...`) instead of binary PNG bytes | Broken/unusable asset in `ewa-reference` | **Excluded / do not use** |

### B. Business-Specific Merchant Logos (Excluded from App Bundle)
15 dynamic `128x128` merchant-uploaded PNG files were found under `../ewa-reference/assets/img/`:
- `logo_4_1779788376_128.png` (`128x128`, visually verified: *Ozil 14 mobile*), `logo_10_1779640799_128.png` (`128x128`, visually verified: *MBUZI I STORE*), plus `logo_23_*`, `logo_28_*`, `logo_29_*`, `logo_32_*`, `logo_38_*`, `logo_54_*`, `logo_128_*`, `logo_139_*`, `logo_142_*`, `logo_166_*`, `logo_205_*`, `logo_209_*`, `logo_220_*` (`128x128`).
- **Decision:** None are eWarrant branding. All merchant logos remain excluded from the APK bundle and must be fetched dynamically per authenticated business/store once exposed by the API.

### C. QR Code Resources
- `../ewa-reference/qr.png` (`320x320` 24-bit RGB PNG): static QR code image sample; never assumed to hold a production payload by filename alone.
- `../ewa-reference/verify.php` & `../ewa-reference/warranty_10860_20261111.pdf`: dynamically render verification QR codes pointing to `https://ewarrant.co.tz/{hash_code}` via `verify.php` (generated on web via `api.qrserver.com/v1/create-qr-code/?size=150x150&data=...`).

### D. Warranty Document Sample
- `../ewa-reference/warranty_10860_20261111.pdf` (`10,727` bytes, 1 page): inspected visually and via text extraction (complete field inventory in Section 5).

---

## 2. Selected Official Brand Assets & Bundled Paths

Only the three verified official eWarrant assets were copied into the Flutter project (`ewa/assets/images/`):

| Bundled Flutter Asset | Copied From (`../ewa-reference/`) | Purpose |
|---|---|---|
| [ewarrant_logo_mark.png](../../assets/images/ewarrant_logo_mark.png) | `uploads/branding/logo_dark_1780691117.png` | Official Gold/Navy `"e"` mark (also source for Android mipmaps & native splash drawables) |
| [ewarrant_wordmark_light.png](../../assets/images/ewarrant_wordmark_light.png) | `assets/img/landing_logo_light_1780985779.png` | Official white wordmark rendered on Navy `#1E3675` / `#102867` Flutter SplashScreen |
| [ewarrant_wordmark_dark.png](../../assets/images/ewarrant_wordmark_dark.png) | `assets/img/landing_logo_dark_1780985851.png` | Official navy wordmark retained for upcoming light-surface screens |

---

## 3. Business-Logo Handling (Discovery Only)

- **Upload Mechanism Observed (Web Reference / Navigation Video):**
  - Business settings (`/pages/business/profile`) expose a **Business Logo** upload control.
  - Store creation (`/pages/business/stores` `Add Store` modal) exposes **Store Logo (optional)** (`PNG`, max `2 MB`) and a **"Use store name and logo on warrants"** checkbox.
- **Asset Naming & Delivery:** Web assets use timestamped 128px square thumbnails (`/assets/img/logo_<id>_<timestamp>_128.png`).
- **OpenAPI v1.0.0 Status:** `ewarrant-openapi.yaml` (`GET /me`, `GET /context`) types `Context.business` and `Store` with `additionalProperties: true`, without a documented `logo_url` / `logo_path` field or multipart logo upload endpoint.
- **Future Mobile Display Locations & Fallback:**
  - **Display targets:** Business Owner & Cashier dashboard header cards, store-switcher list tiles, and generated/previewed warranty header cards.
  - **Recommended fallback:** When no dynamic merchant/store logo URL is returned or reachable, render a branded monogram avatar (1–2 uppercase business/store initials on `AppColors.surfaceVariant` with `#1E3675` border) or storefront icon (`Icons.storefront_outlined`) — never substitute the eWarrant corporate logo or bundle merchant images.

---

## 4. QR Code & Android App Links Feasibility (Discovery Only)

- **Observed QR Payload Format (`verify.php`, `api/warrants/create.php`, `warranty_10860_20261111.pdf`):**
  - 8-character lowercase hex `hash_code` embedded as an HTTPS short URL: `https://ewarrant.co.tz/{hash_code}` (e.g., `https://ewarrant.co.tz/8556c3f4`), with fallback query routes `?code=`, `?c=`, or `?id=` in `verify.php`.
- **Current Web Destination & Authentication:** `verify.php` renders the certificate publicly without login (`Auth::check()` is not required).
- **Android App Links Path & Constraints:**
  - Expected route: Deep-link HTTPS filter for host `ewarrant.co.tz` (`android:autoVerify="true"`), routing short hash paths (`/{8-char-hex}` or `/verify`) into an in-app warranty inspection screen, while keeping `https://ewarrant.co.tz/{hash_code}` fully live as web fallback when the app is not installed.
  - **Hard Dependencies Before Implementation:**
    1. Host `https://ewarrant.co.tz/.well-known/assetlinks.json` returning the finalized Android package identifier and release/Play App Signing SHA-256 certificate fingerprint (blocked while `com.example.ewarrant_mobile` remains provisional).
    2. **API Gap:** `ewarrant-openapi.yaml` currently has **no** public/unauthenticated `/{hash}` JSON endpoint and no `GET /warrants/{id}` endpoint; `/auth/web-session` supports `module: view-warrant` only for authenticated users with a UUID `resource`. A public verification JSON endpoint (or authenticated lookup + public web Custom Tab fallback) must be confirmed before native QR verification is implemented.

---

## 5. Warranty PDF Analysis & Mobile Field Inventory (Discovery Only)

Inspected from `../ewa-reference/warranty_10860_20261111.pdf` (matching web layout patterns in `verify.php`):

1. **Header Banner (Navy `#1E3675` fill, Gold `#F8D800` bottom accent line):**
   - Business Name (`CdeWilliam`) and Business Phone (`0617065852`) top-left (intended position for merchant/store logo when configured)
   - Status pill badge top-right (`ACTIVE`)
   - Section title (`WARRANTY CERTIFICATE`) + `Certificate No. #10860`
2. **Product & Identifier Block (Light tinted surface `#F8FAFC`):**
   - `PRODUCT` (`Kisu`, price `5 TZS`) + `QTY` (`1`)
   - `SERIAL / IMEI NO.` (`1254`) + 1D Code-128 style barcode image
3. **Customer & Dates Grid:**
   - `CUSTOMER` (`Willy`), `PHONE` (`0746525852`), `REGION` (`Dar es Salaam`), `GENDER` (`Male`)
   - `ISSUE DATE` (`11 Nov, 2026`), `EXPIRY DATE` (`18 Nov, 2026`), `PERIOD` (`7 Days`)
4. **Terms & Verification Block:**
   - `TERMS & CONDITIONS` heading + verification link (`https://ewarrant.co.tz/8556c3f4`)
   - Navy footer band containing white QR card (`SCAN QR TO VERIFY WARRANTY`, `Warranty #10860`, `https://ewarrant.co.tz/8556c3f4`)
   - Gold footer bar (`Authenticated Warranty` left; Business Name & Phone right)
5. **Typography & Palette:** Navy `#1E3675`, Gold `#F8D800`, muted slate labels (`#64748B`), neutral card backgrounds (`#FFFFFF` / `#F8FAFC`), Barlow-aligned hierarchy.
6. **Backend PDF Status:** Currently server/web rendered (no PDF binary download/export route exists in `ewarrant-openapi.yaml`). All displayed fields must be retained in a responsive vertical mobile detail layout with future **Download PDF** and **Share PDF** actions (via Android `Share` sheet / `FileProvider`).

---

## 6. Android Adaptive Launcher Icon Implementation

- Generated from `uploads/branding/logo_dark_1780691117.png` using anti-aliased alpha separation of the official Navy `"e"` glyph over solid Gold `#F8D800`:
  - Background color: `android/app/src/main/res/values/colors.xml` (`ic_launcher_background = #F8D800`)
  - Adaptive definition: `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml`
  - Adaptive foreground (`ic_launcher_foreground.png`, Navy `"e"` sized at `62%` inside the `66dp`/`108dp` safe zone) across all 5 densities: `mipmap-mdpi` (`108px`), `mipmap-hdpi` (`162px`), `mipmap-xhdpi` (`216px`), `mipmap-xxhdpi` (`324px`), `mipmap-xxxhdpi` (`432px`)
  - Legacy pre-API 26 icons (`ic_launcher.png`, Gold badge with Navy `"e"`) across all 5 densities: `48px` (`mdpi`), `72px` (`hdpi`), `96px` (`xhdpi`), `144px` (`xxhdpi`), `192px` (`xxxhdpi`)
- Application ID (`com.example.ewarrant_mobile`), namespace, `.debug` suffix, and signing configuration were left completely untouched.

---

## 7. Android Native Splash Implementation

- Colors defined in `values/colors.xml`: Light `#1E3675` (`ewarrant_splash_background_light`), Dark `#102867` (`ewarrant_splash_background_night`).
- **Pre-Android 12:** `drawable/launch_background.xml`, `drawable-v21/launch_background.xml`, `drawable-night/launch_background.xml`, and `drawable-night-v21/launch_background.xml` render the background navy fill + non-stretched centered `ewarrant_splash_badge.png` (`drawable-mdpi` through `xxxhdpi`: `96px`–`384px`).
- **Android 12+ (`API 31+`):** `values-v31/styles.xml` and `values-night-v31/styles.xml` configure `android:windowSplashScreenBackground` (`#1E3675` light / `#102867` dark) and `android:windowSplashScreenAnimatedIcon` (`@drawable/ewarrant_splash_icon_v31`), padded at `45%` (`194px` inside `432px` xxxhdpi) so all rounded badge corners fit comfortably inside Android 12's `2/3` circular mask without cropping.

---

## 8. Flutter Custom Splash UX Changes

- Updated [splash_screen.dart](../../lib/features/authentication/presentation/splash_screen.dart):
  - Matches native splash background (`#1E3675` light / `#102867` dark via `MediaQuery.platformBrightnessOf(context)`).
  - Applies `AnnotatedRegion<SystemUiOverlayStyle>` so status-bar clock/network/battery icons remain light across the native-to-Flutter transition.
  - Displays official [ewarrant_logo_mark.png](../../assets/images/ewarrant_logo_mark.png) badge (`88x88`) and [ewarrant_wordmark_light.png](../../assets/images/ewarrant_wordmark_light.png) wordmark alongside `"Electronic Warrants Management System"`.
  - Replaced `Production · Checking session...` with accessible copy (`"Getting your account ready..."` in Gold `#F8D800` + `"Please wait while we prepare your workspace."` in soft white).
  - Kept session restoration (`initializeSession()`) and routing untouched without artificial `Future.delayed` timers.
- Extended [ew_loading_indicator.dart](../../lib/shared/widgets/ew_loading_indicator.dart) with optional `Color color = AppColors.primaryNavy` so `SplashScreen` renders a high-contrast Gold `#F8D800` spinner cleanly instead of navy-on-navy.

---

## 9. Files Added & Modified

- **Flutter Assets & Config:**
  - `assets/images/ewarrant_logo_mark.png`
  - `assets/images/ewarrant_wordmark_light.png`
  - `assets/images/ewarrant_wordmark_dark.png`
  - `pubspec.yaml`
- **Flutter UI & Tests:**
  - `lib/shared/widgets/ew_loading_indicator.dart`
  - `lib/features/authentication/presentation/splash_screen.dart`
  - `test/app/app_initialization_and_router_test.dart`
- **Android Resources:**
  - `android/app/src/main/res/values/colors.xml`
  - `android/app/src/main/res/values-v31/styles.xml`
  - `android/app/src/main/res/values-night-v31/styles.xml`
  - `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml`
  - `android/app/src/main/res/drawable/launch_background.xml`
  - `android/app/src/main/res/drawable-v21/launch_background.xml`
  - `android/app/src/main/res/drawable-night/launch_background.xml`
  - `android/app/src/main/res/drawable-night-v21/launch_background.xml`
  - `android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png`
  - `android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher_foreground.png`
  - `android/app/src/main/res/drawable-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ewarrant_splash_badge.png`
  - `android/app/src/main/res/drawable-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ewarrant_splash_icon_v31.png`
- **Report:**
  - `docs/task-reports/TASK_006A_R3_REPORT.md`

---

## 10. Automated Verification Results

Executed post-final code edit inside `C:\Users\hp\Documents\ewarranty-project\ewa`:

| Command | Exit Status | Exact Observed Output |
|---|---|---|
| `flutter pub get` | `0` | `Got dependencies!` |
| `flutter analyze` | `0` | `No issues found! (ran in 6.1s)` |
| `flutter test -r expanded` | `0` | `00:16 +97: All tests passed!` (**97** passing tests including `SplashScreen` branding/contrast test) |
| `flutter build apk --debug` | `0` | `Running Gradle task 'assembleDebug'... 69.1s` / `√ Built build\app\outputs\flutter-apk\app-debug.apk` |
| `git diff --check` | `0` | Zero whitespace or conflict-marker issues |

---

## 11. Pixel 7a Visual Verification (Separate from Automated Tests)

- **Install Method:** Upgraded **in-place** (`adb -s emulator-5554 install -r build\app\outputs\flutter-apk\app-debug.apk` -> `Performing Streamed Install / Success`) without uninstalling or wiping app data.
- **Launcher Icon:** Visually confirmed in Pixel Launcher All-Apps drawer — displays crisp circular adaptive Gold `#F8D800` background with centered Navy `"e"` glyph and label `eWarrant`.
- **Android 12+ Native Splash (Light & Dark):** Visually confirmed centered rounded-square Gold+Navy badge on Navy `#1E3675` (light) and Dark Navy `#102867` (night) without corner clipping or stretching.
- **Flutter Custom Splash:** First emulator screenshot pass caught two contrast issues (dark status-bar clock/icons and dark-navy `EwLoadingIndicator` spinner against Navy `#1E3675`); both were corrected via `AnnotatedRegion<SystemUiOverlayStyle>` and `EwLoadingIndicator(color: AppColors.secondaryGold)`, rebuilt, re-installed in-place, and visually re-verified on `emulator-5554`.
- **Session Preservation:** Verified across cold starts (`am start -S`) that the previously authenticated Owner session (`Young William Sadiki`, role `owner`, `eWarrant Business`) automatically restored onto `Owner Dashboard` with `0` `AndroidRuntime:E` or `flutter:E` logcat errors.

---

## 12. Unresolved Client / Backend Requirements

1. Final production Android package identifier (`applicationId`) and Play App Signing SHA-256 certificate needed for App Links (`https://ewarrant.co.tz/.well-known/assetlinks.json`).
2. Documented API contract for merchant/store logos (`logo_url` field in `Context.business` / `Store` schemas and logo upload endpoints).
3. Public unauthenticated warranty verification JSON endpoint (if native verification UI is preferred over web Custom Tab fallback) and `hash_code`/`verify_url` field contract on `/warrants`.
4. Warrant detail (`GET /warrants/{id}`) and certificate PDF export/download endpoint contract for `ewarrant-openapi.yaml`.

---

## 13. Proposed Next Tasks for QR App Links & Warranty PDF

- **`TASK 006A-R4 — Public Verification & QR App Links Setup:`** Implement camera QR scanner for `https://ewarrant.co.tz/{hash_code}`, Android App Links `intent-filter` (pending finalized `applicationId` + server `assetlinks.json`), and verified public certificate / authenticated warrant detail handoff.
- **`TASK 006A-R5 — Responsive Warranty Details, PDF Download & Native Share:`** Build full mobile warranty details layout matching all observed PDF fields (header business/store identity, status pill, product/qty, serial/IMEI barcode view, customer/region/dates grid, expandable Terms, QR code card) plus server PDF download (once API contract is provided) and Android native Share sheet integration.
