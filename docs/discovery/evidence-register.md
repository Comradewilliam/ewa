# Evidence Register — eWarrant Technical Discovery

## 1. Document Overview

This register catalogs all technical evidence examined during technical discovery for the eWarrant native Android Flutter project.

To maintain engineering accuracy, every technical assertion across the discovery documentation is categorized into one of six standardized evidence classes:

1. **HAR Confirmed:** Captured in live HTTP Archive network traffic from `ewarrant.co.tz`.
2. **Visually Observed:** Directly documented in authentic desktop screenshots captured from live browsing sessions.
3. **Extracted Frontend Reference:** Disclosed in client-side HTML, CSS, JavaScript (`app.js`, `datatable.js`, `import-wizard.js`), or web manifest extracted from the website. Unverified against backend.
4. **Client Confirmed:** Stated as an explicit business requirement by the project owner.
5. **Inferred:** Deductive technical conclusion derived from multiple consistent observations.
6. **Unknown / Requires Verification:** Unobserved or ambiguous functionality requiring official backend documentation or live testing.

---

## 2. Evidence Classification Framework

| Evidence Classification | Authority Level | Description & Permitted Usage |
| :--- | :--- | :--- |
| **HAR Confirmed** | **High** | Authentic network traffic containing verified HTTP methods, request URLs, status codes, and JSON response bodies. |
| **Visually Observed** | **High** | Desktop screenshots showing authentic UI layouts, form inputs, table structures, and navigation paths. |
| **Extracted Frontend Reference** | **Medium** | Client-side JavaScript strings and DOM selectors. **Cannot** be assumed to match backend REST contracts without live verification. |
| **Client Confirmed** | **High** | Explicit project governance and business scope directives provided by the project owner. |
| **Inferred** | **Low-Medium** | Reasonable technical assumptions. Must remain provisional until validated. |
| **Unknown / Requires Verification** | **None** | Areas with zero observable production evidence. Must be confirmed by client engineering lead. |

---

## 3. Inventory of Authentic Production Evidence

### 3.1 Network Traffic Captures (HAR Files)

All personal identifying information, phone numbers, names, and session identifiers have been replaced with neutral placeholders.

| File Name | Size (Bytes) | Capture Date | Entries | Verified Observable Activities | Classification |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `ewarrant.co.tz.har` | 1,354,963 | 2026-11-11 | 33 | Unauthenticated login page load (`/login`), PWA manifest load (`/manifest.php`), Google Analytics ping, and unauthenticated poll attempt to `/api/notifications/state` returning `401 Unauthorized`. | **HAR Confirmed** |
| `ewarrant.co.tz2.har` | 1,454,998 | 2026-11-11 | 46 | Authenticated Business Owner dashboard session (`/pages/business/dashboard`), recurring background polls to `/api/notifications/state` returning `200 OK` with unread notification state. | **HAR Confirmed** |
| `ewarrant.co.tz3.har` | 1,492,541 | 2026-11-11 | 48 | Authenticated session on SMS Logs (`/pages/business/sms-logs`), paginated AJAX request to `/api/sms/logs?page=1&per_page=20&search=` returning real dispatch records (`200 OK`), notification polling. | **HAR Confirmed** |

### 3.2 Authentic Desktop Screenshots

A sequential set of 35 full-desktop screenshots captured on 2026-11-11 was cataloged and audited. All customer records and merchant phone numbers have been redacted.

| # | Screenshot Identifier | Resolution | Observed Production Route | Primary Module & Observed Content | Classification |
| :- | :--- | :--- | :--- | :--- | :--- |
| 1 | `Screenshot 2026-11-11 185906.png` | 1918x951 | `/pages/business/sms-logs` | **SMS Logs:** Sent message table, purpose (`Warrant`), redacted phone numbers, status badge (`sent`), timestamps. | **Visually Observed** |
| 2 | `Screenshot 2026-11-11 185933.png` | 1918x949 | `/pages/business/sender-id` | **Sender ID Request:** Form requesting 11-character alphanumeric sender name, registration status query, lock notice. | **Visually Observed** |
| 3 | `Screenshot 2026-11-11 190023.png` | 1918x967 | `/pages/business/sms-templates` | **SMS Templates:** List of system notification templates with message body previews. | **Visually Observed** |
| 4 | `Screenshot 2026-11-11 190041.png` | 1914x946 | `/pages/business/sms-templates` | **Template Editor Modal:** Message textarea, character counter, variable tag placeholders (`{customer_name}`, etc.). | **Visually Observed** |
| 5 | `Screenshot 2026-11-11 190056.png` | 1911x949 | `/pages/business/sms-templates` | **Template Status:** Saved template toggles and listing view. | **Visually Observed** |
| 6 | `Screenshot 2026-11-11 190142.png` | 1918x961 | `/pages/business/warrant-periods` | **Warranty Periods:** Durations table (e.g. 1 Month, 3 Months, 6 Months, 1 Year, 2 Years). | **Visually Observed** |
| 7 | `Screenshot 2026-11-11 190208.png` | 1917x949 | `/pages/business/terms` | **Warranty Terms:** Standard terms & conditions templates configured for warranty certificates. | **Visually Observed** |
| 8 | `Screenshot 2026-11-11 190229.png` | 1918x966 | `/pages/business/terms` | **Terms Editor Modal:** Rich text terms editor and disclaimer inputs. | **Visually Observed** |
| 9 | `Screenshot 2026-11-11 190300.png` | 1918x889 | `/pages/business/profile` | **Business Settings:** Business profile inputs, logo upload, contact phone, region selection. | **Visually Observed** |
| 10 | `Screenshot 2026-11-11 190323.png` | 1918x943 | `/pages/business/profile` | **Settings Form:** Physical store address, tax/TIN configuration, branding preview. | **Visually Observed** |
| 11 | `Screenshot 2026-11-11 190338.png` | 1918x954 | `/pages/business/stores` | **Stores / Branches:** Multi-branch table, store codes, store names, assigned cashier counts. | **Visually Observed** |
| 12 | `Screenshot 2026-11-11 190403.png` | 1917x963 | `/pages/business/activity` | **Activity Audit Log:** Chronological activity log of warranty issuances and account events. | **Visually Observed** |
| 13 | `Screenshot 2026-11-11 190444.png` | 1918x964 | `/pages/business/reports` | **Warrant Reports:** Graphical analytics of warranty issuances, active vs expired volume. | **Visually Observed** |
| 14 | `Screenshot 2026-11-11 190505.png` | 1918x958 | `/pages/business/reports` | **Financial Summary:** Recorded sales totals (TZS), average warranty transaction value. | **Visually Observed** |
| 15 | `Screenshot 2026-11-11 190524.png` | 1918x942 | `/pages/business/reports` | **Reports Filter Bar:** Date range filter buttons and Store branch dropdown selector. | **Visually Observed** |
| 16 | `Screenshot 2026-11-11 190544.png` | 1918x877 | `/pages/business/subscriptions` | **Credit Packages:** Pricing matrix for Warrant & SMS credit bundles in TZS. | **Visually Observed** |
| 17 | `Screenshot 2026-11-11 190559.png` | 1918x960 | `/pages/business/subscriptions` | **Package Checkout Modal:** Order confirmation dialog and payment channel selection. | **Visually Observed** |
| 18 | `Screenshot 2026-11-11 190630.png` | 1915x894 | `/pages/business/credits` | **Buy Warrant Credits:** Quick credit top-up view and current credit balance badge. | **Visually Observed** |
| 19 | `Screenshot 2026-11-11 190656.png` | 1918x946 | `/pages/business/credits` | **Credits Ledger:** Historical log of credit deductions per warrant and credit purchases. | **Visually Observed** |
| 20 | `Screenshot 2026-11-11 190717.png` | 1918x955 | `/pages/business/public-profile` | **Public Profile (Premium):** Public business profile settings, social media links. | **Visually Observed** |
| 21 | `Screenshot 2026-11-11 190744.png` | 1917x934 | `/pages/business/support` | **Support & Help Desk:** Support ticket history, contact links, FAQs. | **Visually Observed** |
| 22 | `Screenshot 2026-11-11 190819.png` | 1918x957 | `/pages/business/whatsapp` | **WhatsApp Integration:** WhatsApp Cloud API status card and automated notification toggles. | **Visually Observed** |
| 23 | `Screenshot 2026-11-11 190834.png` | 1918x961 | `/pages/business/sms` | **Bulk SMS Composer:** Campaign composer, audience selector, message body textarea. | **Visually Observed** |
| 24 | `Screenshot 2026-11-11 190853.png` | 1912x961 | `/pages/business/cashiers` | **Cashiers Management:** Cashier accounts table, assigned store badges, status toggles. | **Visually Observed** |
| 25 | `Screenshot 2026-11-11 190916.png` | 1914x973 | `/pages/business/reviews` | **Customer Reviews:** Star ratings and customer feedback submitted via public certificates. | **Visually Observed** |
| 26 | `Screenshot 2026-11-11 190934.png` | 1918x949 | `/pages/business/google-contacts` | **Google Contacts:** OAuth connection card, account status, contact sync counts. | **Visually Observed** |
| 27 | `Screenshot 2026-11-11 191000.png` | 1918x946 | `/pages/business/google-contacts` | **Contact Mapping & Import:** Column mapping interface for customer contact import. | **Visually Observed** |
| 28 | `Screenshot 2026-11-11 191020.png` | 1918x954 | `/pages/business/customers` | **Customer Directory:** Directory table with phone numbers, regions, customer notes. | **Visually Observed** |
| 29 | `Screenshot 2026-11-11 191041.png` | 1918x952 | `/pages/business/customers` | **Customer Detail View:** Individual customer profile, active warranty certificates. | **Visually Observed** |
| 30 | `Screenshot 2026-11-11 191102.png` | 1918x961 | `/pages/business/stock-dashboard` | **Stock Dashboard (New):** Inventory overview, low stock alerts, stock adjustment buttons. | **Visually Observed** |
| 31 | `Screenshot 2026-11-11 191152.png` | 1918x946 | `/pages/business/invoices` | **Invoices & Sales:** Invoice list, payment status badges (`Paid`, `Pending`, `Partial`), receipt actions. | **Visually Observed** |
| 32 | `Screenshot 2026-11-11 191220.png` | 1918x952 | `/pages/business/warrants` | **Warranty Certificates List:** Warrant table, certificate numbers, serial/IMEI, customer name, expiry. | **Visually Observed** |
| 33 | `Screenshot 2026-11-11 191235.png` | 1918x945 | `/pages/business/dashboard` | **Main Dashboard (Top):** Store switcher chip, quick action buttons (`New Warrant`, `New Sale`). | **Visually Observed** |
| 34 | `Screenshot 2026-11-11 191250.png` | 1918x963 | `/pages/business/dashboard` | **Main Dashboard (Metrics):** Metrics cards (Active Warrants, Recorded Sales, Issued Warrants, Credits). | **Visually Observed** |
| 35 | `Screenshot 2026-11-11 191317.png` | 1918x951 | `/pages/business/dashboard` | **Main Dashboard (Bottom):** Financial summary chart, recent warranty dispatches, zero-credits modal. | **Visually Observed** |

---

## 4. Extracted Frontend References (Unverified Against Backend)

The following assets exist in client-side HTML, CSS, or JS bundles. They represent frontend references only and are **not** confirmed REST endpoints:

- `pages/business/dashboard.html`: Sidebar navigation DOM structure, meta tag `meta[name="ew-store-context"]`.
- `login.html`: Phone and password input fields, meta tag `meta[name="csrf-token"]`.
- `assets/js/app.js`: Client-side helper invoking string endpoints (`/api/auth/login`, `/api/context/active-store`, `/api/products/search`, `/api/customers/search`, `/api/notifications/state`).
- `js/datatable.js`: Client-side table rendering script with pagination control and 400ms search debounce.
- `js/import-wizard.js`: Column mapping script referencing `/api/imports/preview`.
- `manifest.php`: PWA manifest definition.

---

## 5. Non-Authoritative Artificial Prototypes

The following files are artificial reference materials generated by prior Antigravity sessions and **must not** be treated as production specifications:

- `api/auth/*.php`, `api/context/*.php`, `api/customers/*.php`, `api/notifications/*.php`, `api/products/*.php`, `api/warrants/*.php`
- `config/database.php`
- `data/ewarrant.sqlite`
- `includes/Auth.php`
- `router.php`, `start_server.bat`
- Promotional claims in `register.php` (such as "50 Free Credits") — unverified prototype text.

---

## 6. Summary of Evidence Confidence

| Dimension | Classification | Primary Evidence Basis | Notes |
| :--- | :--- | :--- | :--- |
| **Web UI & Navigation** | **Visually Observed** | 35 desktop screenshots + `dashboard.html` | High confidence for web UI layout and navigation structure. |
| **User Role Distinction** | **Client Confirmed / Observed** | Project requirements & `app.js` store context | Confirmed roles: Business Owner & Cashier. Cashier permissions require authorized testing. |
| **Web Auth Flow** | **Visually Observed / Extracted** | `login.html` & `app.js` | Web uses phone & password with session cookie. |
| **Mobile Auth Contract** | **Unknown / Requires Verification** | None | Must be provided in official client API documentation. |
| **Notification State API** | **HAR Confirmed** | HAR 2 & HAR 3 captures | `GET /api/notifications/state` exact response verified. |
| **SMS Logs API** | **HAR Confirmed** | HAR 3 capture | `GET /api/sms/logs?page=1&per_page=20&search=` verified. |
| **All Other REST APIs** | **Extracted Frontend Reference (Unverified)** | `app.js`, `create-warrant.php` | Request/response schemas unknown until official API docs provided. |
| **Internet Requirement** | **Client Confirmed** | Project owner directive | Mandatory internet connectivity at all times. No offline sync. |
