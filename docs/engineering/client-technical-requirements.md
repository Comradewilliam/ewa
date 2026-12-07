# Client Technical Requirements & Onboarding Checklist

**Prepared For:** Project Owner & eWarrant Backend Engineering Team  
**Prepared By:** Mobile Engineering Team  
**Purpose:** Single consolidated specification of all technical documentation, credentials, test resources, and policy decisions required before mobile development begins.

---

## Section A — Mandatory P0 Implementation Blockers *(Must Provide Before Flutter API Integration)*

1. **Official Production REST API Documentation**
   - Provide OpenAPI (Swagger) specification, Postman collection, or structured endpoint reference for all business modules.
   - Must specify exact URLs, HTTP methods, query/path parameters, JSON request schemas, JSON response envelopes (including pagination structure), and error formats.
   - *Context:* Only `GET /api/notifications/state` and `GET /api/sms/logs` are currently confirmed from HAR captures; all other APIs (`/api/auth/login`, `/api/warrants/create`, `/api/commerce/catalog`, etc.) exist only as unverified strings in web JS or prototypes.

2. **Authoritative Production / Staging API Base URLs**
   - Confirm exact base domain(s) for mobile traffic (e.g., `https://ewarrant.co.tz` vs dedicated `https://api.ewarrant.co.tz`).
   - Confirm whether TLS 1.2/1.3 certificates and CORS/header rules allow native mobile HTTP clients (`Dio`) directly.

3. **Mobile Authentication & Session Contract**
   - Specify how the Flutter app should authenticate:
     - Token-based (Bearer JWT / API Token + refresh mechanism & TTL), **OR**
     - Stateful session cookies (`PHPSESSID` + `X-CSRF-TOKEN`).
   - Specify exact JSON returned on login: user ID, `role` (`business_owner` vs `cashier`), assigned `stores`, **23 permission flags**, **entitlement flags** (`stock_unlocked`, `subscription_active`, `sender_id_unlocked`), and cashier visibility flags (`show_buying_price`, `show_profit`).

4. **Test / Staging Backend Environment**
   - Provide a staging/sandbox backend URL (strongly preferred) OR authorize a dedicated isolated sandbox business account on production so automated and manual QA tests do not pollute live merchant analytics or consume live credits.

5. **Test User Accounts (Business Owner & Cashier)**
   - **Test Business Owner Account(s):**
     - Phone number + password.
     - Configured with **at least 2 active Store branches** (to test store switching and Merge Stores).
     - Access to an **unlocked Stock Dashboard**, **active Subscription / Public Profile**, and sample Warrants, Invoices, Customers, Products, Reviews, and Reports.
   - **Test Cashier / Employee Account(s):**
     - Phone number + password for a **single-store Cashier** and a **multi-store Cashier** with specific permissions toggled ON/OFF to verify both UI hiding and server-side `403` enforcement.

6. **Testing Credits & Payment Sandbox**
   - Provide test Warrant/Invoice, SMS, and WhatsApp credits on the staging/test account so warranty issuance, invoice SMS, Bulk SMS, WhatsApp notifications, and `Sender ID` unlock flows can be tested end-to-end.
   - Provide Selcom sandbox / test mobile money flow instructions (or confirm safe test values).

---

## Section B — Required Business & Technical Clarifications *(Needed Prior to Feature Completion)*

7. **Selcom Mobile Checkout & Google Play Policy Alignment**
   - Confirm exact API flow for credit top-ups and 1/6/12-month subscriptions on Android (Selcom USSD STK push + polling endpoint vs secure In-App Browser/WebView).
   - **Validation Rule Check:** In `Recording 2026-11-25 014140.mp4` (`04:38`), a `061...` mobile number returned `"Payment phone must be a valid Tanzanian mobile number."` while a `074...` number succeeded (`05:02`). Confirm the exact accepted Tanzanian mobile prefix regex (`06x`, `07x`, `255...`).
   - **Google Play Policy Check:** Confirm whether purchasing Warrant/SMS credits and Software Subscriptions inside an Android Play Store app requires external web billing notices or Play Billing compliance review for this business model.

8. **SMS & WhatsApp Dispatch Behavior**
   - Confirm whether creating a Warrant (`API-08`) or Invoice (`API-13`) triggers SMS/WhatsApp dispatches **automatically on the backend**, or requires separate client API calls.
   - Confirm server-side credit calculation for the observed Business Settings rule: *"One warrant credit includes up to 2 SMS segments. Extra SMS segments cost 0.5 warrant credits each."*

9. **Multi-Branch & Cashier Backend Rules**
   - Confirm exact machine names for all **23 permission toggles** observed in `/pages/business/cashiers`.
   - Confirm whether Cashier store context is sent via an HTTP header/query parameter (`store_id`) per request or stateful server session (`/api/context/active-store`).
   - Confirm whether backend APIs enforce `Show buying price to cashiers` and `Show profit to cashiers` by omitting/nulling fields or relying on UI hiding.

10. **Unlocked Stock Dashboard & Public Profile Specifications**
    - Because both `Screenshot 2026-11-11` and the `2026-11-25` video captured a locked test account, provide walkthrough documentation/screenshots or test access covering:
      - `Stock Dashboard` sub-modules (`Stock & Sales Tracking`, `Tracking Returns`, `Pending Sales`, `Create Mkeka`, `Purchases`, `Pre-Purchases`, `Transfers`, `Expenses`).
      - `Public Profile` unlocked fields and public URL format.
      - `Warrant Products` page UI when `"Show Warrant Products menu item in the sidebar"` is enabled.

11. **Google Contacts OAuth & Mobile Deep Links**
    - Confirm whether Google Contacts OAuth stays strictly web-browser driven (`Custom Tabs`) returning to backend callback URLs, or requires native Android Google Sign-In OAuth client IDs (SHA-1 fingerprints).
    - Confirm Android App Links (`assetlinks.json`) configuration if `https://ewarrant.co.tz/{hash}` QR links should open directly in the Flutter app.

12. **Official Branding Assets & Release Identity**
    - Confirm Android Application ID (e.g., `tz.co.ewarrant.app`), app display name, adaptive app icon vector/PNG assets, splash screen branding, and Play Store privacy policy / data deletion URLs.

13. **Localization & Data Consistency Rules**
    - Confirm whether the Android app should ship in **English only**, **Swahili only**, or **user-selectable EN / SW** (currently web UI mixes English chrome with Swahili banners/checkout copy).
    - Clarify the `Warrant Detail Report` anomaly observed in the `2026-11-25` video (`05:14`) where an expired-date record still showed `Status: active` and incremented both `ACTIVE: 1` and `EXPIRED: 1`.

---

## Section C — Optional Future Scope Confirmations *(Deferred to Post-MVP Unless Requested)*

Please confirm if any of the following should remain deferred to **P4 (Post-MVP)** as planned:
- **Camera Barcode/QR Scanner (`mobile_scanner`):** Proposed for MVP counter efficiency (serial/IMEI + public QR verification) — please confirm approval.
- **Biometric Login (`local_auth`):** Deferred (P4).
- **Bluetooth Thermal ESC/POS Printing:** Deferred (P4); initial release uses native Android PDF/PNG share sheet.
- **Firebase Cloud Messaging (FCM):** Deferred (P4); initial release polls `GET /api/notifications/state` while active in foreground.
- **Native Device Contacts (`READ_CONTACTS`):** Deferred (P4); relies on existing Google Contacts web flow or manual entry.
