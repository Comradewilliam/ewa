# Changelog

All notable changes to the **eWarrant Native Android Application** (`tz.co.ewarrant.mobile`) are documented in this file.

## [1.0.1] (1.0.1+2) - 2026-12-21

### Added
- **Category Cards -> Drill-Down Navigation (`Operations` & `Manage`):**
  - Replaced long flat module lists on the **Operations** and **Manage** tabs with scannable Category Cards (`Inventory & Stock`, `Sales & Invoices`, `Customers`, `Warrants`, `Finance`, `Administration`, `Billing & Plan`, `Analytics & Feedback`, `Business Settings`, `Support`) showing module counts and concise summaries.
  - Added `OwnerCategoryModulesScreen` drill-down view while keeping direct cross-category module search when typing in the search bar and keeping the compact 5-item direct list on **Messaging**.
- **In-App QR Code Verification Scanner (`mobile_scanner`):**
  - Added full-screen camera QR scanner (`QrScannerScreen`) with Torch/Flash toggle, scan-frame overlay, single-scan lock, cooldown-throttled invalid-QR toast feedback, and graceful camera permission handling.
  - Added strict pure-Dart `EwarrantQrValidator` normalizing official `ewarrant.co.tz/<code|verify?...>` links to `https://ewarrant.co.tz/...` while blocking all external hosts, subdomains, unsafe schemes, `/api/...`, and `/mobile-auth.php`.
  - Added `InAppPortalScreen.publicVerification` opening verified QR links seamlessly inside the origin-pinned in-app WebView (`https://ewarrant.co.tz`).
  - Added 1-tap QR scanner entry points in the AppBar of both `OwnerDashboardShell` and `CashierDashboardShell`, plus a `Scan QR` action on `WarrantsDirectoryView`.

---

## [1.0.0] (1.0.0+1) - 2026-11-30

### Added
- **Initial Production Android Release (`tz.co.ewarrant.mobile`):**
  - Complete **31 / 31** native OpenAPI v1 endpoint coverage across Authentication, Context & Multi-Store Switcher, Dashboard KPIs, Credits & Subscription Status, Warrants Issuance & Directory, Customers Directory, Stock Catalog & Receipts, Purchases, Sales & Returns, Invoices, Finance Ledger, Bulk SMS Campaigns, Notifications, Warrant Reports, and Support Conversations.
  - Authoritative post-login `GET /api/v1/context` hydration (`business['name']`, `permissions[]`, `stores[]`, `active_store_id` / `active_store` fallback) and fail-closed session restoration, token refresh serialization, UUID v4 `Idempotency-Key` write safety, and strict Cashier cost/financial redaction.
  - Clean production UI with floating auto-dismissing auth/credit notices, real business identity headers, and 1-tap Owner Quick Actions (`Issue Warrant`, `Quick Sale`, `Create Invoice`, `Customers`).
  - Hardened `InAppPortalScreen` (`webview_flutter`) keeping all web-backed modules and certificate views/exports inside the app under strict `https://ewarrant.co.tz` origin pinning.
  - Google Play Store release hardening: R8 minification & resource shrinking, `cleartextTrafficPermitted="false"` network security config, disabled device backups for keystore-backed credentials, and Google Play Payments Policy compliance.
