# Client Technical Requirements & Onboarding Checklist

**Prepared For:** Project Owner & eWarrant Backend Engineering Team  
**Prepared By:** Mobile Engineering Team  
**Purpose:** Single consolidated specification of all technical documentation, credentials, test resources, and policy decisions required before mobile development begins.

---

## Section A — Implementation & Testing Prerequisites *(Foundation vs. Integration vs. Module Testing)*

> [!NOTE]
> **Task 005 Flutter Foundation Approved:** Flutter foundation work (`ewarrant_mobile`, design system, architecture, Dio/Riverpod/GoRouter abstractions, mocked unit/widget tests, and initial UI shells) **can proceed independently** of staging availability, missing CRUD endpoints, and Google Play payment policy resolution. Payment UI and purchase integration remain strictly excluded until the billing decision is resolved.

### A.1 Confirmed Client Decisions Baseline

1. **Staging Environment:** No staging API currently exists; the client has agreed to provision one when requested.
2. **Interim Web-Only Modules (`POST /auth/web-session`):** `POST /api/v1/auth/web-session` is the officially intended integration mechanism for modules without native REST APIs.
3. **Missing API Expansion:** The client agrees to develop missing CRUD API endpoints (tracked separately in [backend-api-extension-register.md](./backend-api-extension-register.md)).
4. **Distribution Channel:** The application will be distributed through the **Google Play Store**.
5. **Payment Intent:** The client intends to initiate credit/subscription payments from the application through a **mobile money USSD push** (Selcom), subject to mandatory Google Play Billing compliance review before implementation.

### A.2 Mandatory Blockers Before Production-Like Backend Integration

1. **Official `/api/v1` Schema Completions (Post-Audit Gaps)**
   - The official OpenAPI `3.1.0` spec (`https://ewarrant.co.tz/api/v1/openapi`, v1.0.0) documents **31 operations** across **28 paths**, using Bearer access tokens (15-min TTL) + rotating refresh tokens and `Idempotency-Key` UUIDs.
   - Before wiring live feature repositories, the backend team must still supply:
     - Concrete JSON schemas/examples for `Context.user`, `Context.business`, `Context.permissions[]`, `ListData.items[]`, `/warrants/form-options`, `/subscriptions/status`, `/reports/warrants`, and mutation responses.
     - Complete `error.code` catalog (including whether `403` distinguishes permission denial, entitlement lock, and store-scope violation).
     - Refresh token TTL and revocation/reuse error codes.
     - `POST /auth/web-session` full verification contract (see Section B.7a below).
   - Client-agreed missing CRUD expansions are tracked in [backend-api-extension-register.md](./backend-api-extension-register.md) and must not be assumed implemented or documented until added to `/api/v1` OpenAPI.

2. **Authoritative Production / Staging API Base URLs**
   - Production Base URL confirmed: `https://ewarrant.co.tz/api/v1`.
   - Separate **Staging Base URL** must be provisioned before production-like write integration testing.

3. **Staging Environment Requirements *(Prerequisite for Write Integration Testing — Not a Blocker to Flutter Foundation)***
   - **Separate staging API base URL** isolated from production (`ewarrant.co.tz`).
   - **Test Owner and Cashier accounts** (including single-store and multi-store Cashier accounts with varied permissions).
   - **Representative test data** (multi-store branches, warrants, invoices, customers, products, unlocked Stock Dashboard, active subscription, and reports).
   - **Isolated database** so automated and manual integration write tests (`POST /warrants`, `POST /sales`, `POST /invoices`, `POST /stock/receipts`) never mutate live merchant records.
   - **Payment sandbox / simulation** environment for testing credit/subscription state changes safely without real charges (only if/when purchase integration is policy-approved).
   - **Safe test transaction cleanup** mechanism or reset procedure between QA runs.

---

## Section B — Required Business & Technical Clarifications *(Needed Prior to Feature Completion)*

7. **Google Play Distribution & Payment Compliance *(Critical Policy Gate)***
   - **Confirmed Client Context:**
     - Distribution via **Google Play Store** is confirmed.
     - Client intends to initiate credit and subscription purchases from the mobile app via **mobile money USSD push (Selcom)**.
     - Official `/api/v1` currently contains no native payment initiation endpoints (`credits` and `subscriptions` are listed only in `POST /auth/web-session`).
   - **Mandatory Compliance Analysis:**
     - Credits and subscriptions may constitute in-app digital features or cloud software services under Google Play's Payments Policy.
     - **Tanzania is not listed in Google Play's currently documented User Choice Billing / alternative billing markets.**
     - Therefore, **Selcom must NOT be assumed permissible for Google Play-distributed in-app digital purchases.**
     - Official policy references:
       - [Google Play Payments Policy](https://support.google.com/googleplay/android-developer/answer/9858738)
       - [User Choice Billing / Eligible Markets](https://support.google.com/googleplay/android-developer/answer/13821247)
       - [Understanding Google Play's Payments Policy](https://support.google.com/googleplay/android-developer/answer/10281818)
   - **Formal Policy Decision Required Before Purchase Flow Implementation:**
     Evaluate and obtain formal sign-off across:
     - **Option A — Google Play Billing:** Use Google Play Billing for in-app digital credit/subscription purchases *(note: not yet approved by the client)*.
     - **Option B — Consumption-Only Mobile Application:** Exclude in-app purchase UI, external payment links, and Selcom triggers from the Play-distributed Android app; merchants consume credits/subscriptions purchased via the web portal outside the app (verified against Play external-link/account rules).
     - **Option C — Applicable Alternative Billing Exception/Program:** Only if formal legal/policy eligibility is established under Google Play rules for the exact product category and market.
   - **Hard Implementation Rule:** **Do NOT implement Selcom checkout UI, payment initiation calls, or any external payment CTA inside the Flutter app pending formal compliance approval.** Also confirm TZ mobile prefix regex (`06x` vs `07x`) if any compliant payment flow is ever built.

7a. **`POST /auth/web-session` Verification Requirements *(Before Hybrid Handoff Implementation)***
   - `POST /api/v1/auth/web-session` is the client-approved strategy for web-only modules (covering 40 `module` enums).
   - **Do NOT implement `web-session` handoff until the following contract details are verified:**
     1. **Response structure:** Exact JSON keys inside `data` (handoff URL vs token, expiry timestamp).
     2. **Single-use token handling:** Confirm one-time consumption behavior and error handling on reload/back-navigation.
     3. **Expiration:** Confirm 2-minute TTL enforcement and clock-skew behavior.
     4. **Browser handoff destination:** Exact destination URLs for all 40 modules and `resource` UUID handling for `view-warrant`.
     5. **Chrome Custom Tabs compatibility:** Confirm handoff works reliably in Android Chrome Custom Tabs (session cookie isolation, redirects, no custom HTTP headers required by browser).
     6. **Cashier authorization:** Confirm how `web-session` enforces Cashier permissions and store scope on the target web page.
     7. **CSRF / session behavior:** Confirm how the browser session obtains CSRF tokens and survives form submissions inside Custom Tabs.
     8. **Logout and session invalidation:** Confirm whether `POST /api/v1/auth/logout` revokes active `web-session` browser sessions and vice versa.
   - **Security Rule:** **Never log or persist one-time `web-session` tokens/URLs unnecessarily.**

8. **SMS & WhatsApp Dispatch Behavior**
   - Confirm whether creating a Warrant (`API-08`) or Invoice (`API-13`) triggers SMS/WhatsApp dispatches **automatically on the backend**, or requires separate client API calls.
   - Confirm server-side credit calculation for the observed Business Settings rule: *"One warrant credit includes up to 2 SMS segments. Extra SMS segments cost 0.5 warrant credits each."*

9. **Multi-Branch & Cashier Backend Rules**
   - Confirm exact machine names for all **23 permission toggles** observed in `/pages/business/cashiers`.
   - Confirm whether Cashier store context is sent via an HTTP header/query parameter (`store_id`) per request or stateful server session (`/api/context/active-store`).
   - Confirm whether backend APIs enforce `Show buying price to cashiers` and `Show profit to cashiers` by omitting/nulling fields or relying on UI hiding.

10. **Unlocked Stock Dashboard Entitlement Rule, Unlocked Views & Public Verification UI**
    - Because both `Screenshot 2026-11-11` and the `2026-11-25` video captured a locked test account, confirm the exact backend **Stock Dashboard unlock entitlement rule** (`UNKNOWN / REQUIRES CLIENT CONFIRMATION` — visible UI copy states `"Unlock Stock Dashboard for free"` / `"Stock Dashboard ni bure – nunua credits mara moja tu"` implying a credit purchase requirement, which does not specify minimum quantity, qualifying credit/package types, or adjustment exclusions).
    - Provide walkthrough documentation/screenshots or test access covering:
      - `Stock Dashboard` sub-modules (`Stock & Sales Tracking`, `Tracking Returns`, `Pending Sales`, `Create Mkeka`, `Purchases`, `Pre-Purchases`, `Transfers`, `Expenses`).
      - `Public Profile` unlocked fields and public URL format.
      - `Warrant Products` page UI when `"Show Warrant Products menu item in the sidebar"` is enabled.
      - Live **Public Warranty Verification** UI (`/{hash}` / `/verify`) and whether a public JSON verification API and public review submission API exist.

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
