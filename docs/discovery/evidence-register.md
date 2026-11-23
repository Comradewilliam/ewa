# Evidence Register — eWarrant Technical Discovery

## 1. Document Overview

This document catalogs all technical evidence examined during **Task 001 — Technical Discovery** for the eWarrant native Android Flutter project.

To maintain engineering integrity, all assets are classified by origin and confidence level:
- **Authentic Production Evidence:** Artifacts captured directly from live interactions on `https://ewarrant.co.tz/`.
- **Extracted Reference Materials:** Client-side HTML, CSS, fonts, and JavaScript assets obtained via browser source extraction.
- **AI-Generated Prototype Materials:** Inferred PHP files, SQLite databases, and test routers produced during prior Antigravity exploratory tasks. These are **non-authoritative secondary clues only**.

---

## 2. Evidence Classification Framework

| Evidence Class | Description | Authority Level | Permitted Usage |
| :--- | :--- | :--- | :--- |
| **Class A: Authentic Production Evidence** | Desktop screenshots captured from live sessions; raw HTTP Archive (HAR) files captured from browser sessions. | **High (Authoritative for UI & Network traffic)** | Primary source for screen layout, UI copy, observable network calls, headers, and workflows. |
| **Class B: Extracted Client-Side Assets** | Extracted HTML files, stylesheets, JavaScript libraries (`app.js`, `datatable.js`, `import-wizard.js`), web manifest. | **Medium-High (Authoritative for frontend contracts)** | Source for UI components, client validation rules, DOM selectors, meta tags, and endpoints called by JS. |
| **Class C: AI-Generated Prototypes** | Generated PHP scripts (`api/*`, `includes/Auth.php`), SQLite schema (`ewarrant.sqlite`), mock routers. | **Low (Non-Authoritative Clues Only)** | Contextual reference for field names and legacy assumptions. **Never** treat as production API contracts. |

---

## 3. Inventory of Authentic Production Evidence (Class A)

### 3.1 Network Traffic Captures (HAR Files)

All three HAR files were inspected in an isolated environment. Personal Identifiable Information (PII), session cookies, and authentication tokens have been redacted.

| File Name | Size (Bytes) | Capture Timestamp | Total Entries | Primary Observable Activities |
| :--- | :--- | :--- | :--- | :--- |
| `ewarrant.co.tz.har` | 1,354,963 | 2026-11-11 12:16 | 33 | Unauthenticated login page load (`/login`), PWA manifest fetch (`/manifest.php`), Google Analytics trigger, and unauthenticated poll attempt to `/api/notifications/state` returning `401 Unauthorized`. |
| `ewarrant.co.tz2.har` | 1,454,998 | 2026-11-11 12:22 | 46 | Authenticated Business Owner dashboard session (`/pages/business/dashboard`), multiple successful background polls to `/api/notifications/state` returning `200 OK` with unread notification badges. |
| `ewarrant.co.tz3.har` | 1,492,541 | 2026-11-11 18:58 | 48 | Authenticated session on SMS Logs (`/pages/business/sms-logs`), paginated AJAX request to `/api/sms/logs?page=1&per_page=20&search=` returning real warranty SMS dispatch records, ongoing notification polling. |

### 3.2 Authentic Desktop Screenshots (Class A)

A sequential set of 35 full-desktop screenshots captured on 2026-11-11 between 18:59:06 and 19:13:17 UTC was cataloged and OCR-analyzed.

| # | File Name | Captured (UTC) | Resolution | Observed Production Route | Primary Module & Observed Content |
| :- | :--- | :--- | :--- | :--- | :--- |
| 1 | `Screenshot 2026-11-11 185906.png` | 18:59:06 | 1918x951 | `/pages/business/sms-logs` | **SMS Logs:** Sent message table, phone numbers, warranty link notifications, dispatch timestamps. |
| 2 | `Screenshot 2026-11-11 185933.png` | 18:59:34 | 1918x949 | `/pages/business/sender-id` | **Sender ID Request:** 11-char custom sender ID form, business registration & stamp questions, locked package notice. |
| 3 | `Screenshot 2026-11-11 190023.png` | 19:00:23 | 1918x967 | `/pages/business/sms-templates` | **SMS Templates:** List of system templates (`Warrant Created`, `Warrant Expiry Notice`, `Stock Notice`), placeholder tokens. |
| 4 | `Screenshot 2026-11-11 190041.png` | 19:00:41 | 1914x946 | `/pages/business/sms-templates` | **Template Editor Modal:** Message body editor, character counter, dynamic tag insertions (`{customer_name}`, `{product_name}`, etc.). |
| 5 | `Screenshot 2026-11-11 190056.png` | 19:00:57 | 1911x949 | `/pages/business/sms-templates` | **Template State:** Saved template status indicators and activation toggles. |
| 6 | `Screenshot 2026-11-11 190142.png` | 19:01:42 | 1918x961 | `/pages/business/warrant-periods` | **Warranty Periods:** Period management table (e.g. 1 Month, 3 Months, 6 Months, 1 Year, 2 Years), custom duration editor. |
| 7 | `Screenshot 2026-11-11 190208.png` | 19:02:08 | 1917x949 | `/pages/business/terms` | **Warranty Terms:** Terms and conditions templates for warranty certificates, terms selector. |
| 8 | `Screenshot 2026-11-11 190229.png` | 19:02:29 | 1918x966 | `/pages/business/terms` | **Terms Editor Modal:** Rich text terms editor, language options, legal disclaimer defaults. |
| 9 | `Screenshot 2026-11-11 190300.png` | 19:03:00 | 1918x889 | `/pages/business/profile` | **Business Settings:** Business profile configuration, business logo upload, contact phone, region selection. |
| 10 | `Screenshot 2026-11-11 190323.png` | 19:03:24 | 1918x943 | `/pages/business/profile` | **Settings Form:** Store physical address, tax/TIN settings, branding preview. |
| 11 | `Screenshot 2026-11-11 190338.png` | 19:03:39 | 1918x954 | `/pages/business/stores` | **Stores / Branches:** Multi-branch management table, store code, store name, assigned cashiers. |
| 12 | `Screenshot 2026-11-11 190403.png` | 19:04:04 | 1917x963 | `/pages/business/activity` | **Activity Audit Log:** Chronological activity stream of warranty issuances, logins, and settings updates. |
| 13 | `Screenshot 2026-11-11 190444.png` | 19:04:44 | 1918x964 | `/pages/business/reports` | **Warrant Reports:** Graphical warranty issue analytics, period trends, active vs expired breakdown. |
| 14 | `Screenshot 2026-11-11 190505.png` | 19:05:06 | 1918x958 | `/pages/business/reports` | **Financial Summary:** Recorded sales summary, average warranty transaction value, credit purchase history. |
| 15 | `Screenshot 2026-11-11 190524.png` | 19:05:24 | 1918x942 | `/pages/business/reports` | **Reports Filter Bar:** Date range selectors (`Today`, `Yesterday`, `This Month`, custom dates) and Store filter dropdown. |
| 16 | `Screenshot 2026-11-11 190544.png` | 19:05:45 | 1918x877 | `/pages/business/subscriptions` | **Credit Packages:** Pricing matrix for Warrant & SMS credit bundles, features per tier, TZS pricing. |
| 17 | `Screenshot 2026-11-11 190559.png` | 19:05:59 | 1918x960 | `/pages/business/subscriptions` | **Package Checkout Modal:** Order confirmation, payment method selection (Mobile Money / Cards). |
| 18 | `Screenshot 2026-11-11 190630.png` | 19:06:30 | 1915x894 | `/pages/business/credits` | **Buy Warrant Credits:** Quick top-up interface, current credit balance, mobile money prompt. |
| 19 | `Screenshot 2026-11-11 190656.png` | 19:06:57 | 1918x946 | `/pages/business/credits` | **Credits Ledger:** Historical log of credit consumptions per warrant and credit additions. |
| 20 | `Screenshot 2026-11-11 190717.png` | 19:07:18 | 1918x955 | `/pages/business/public-profile` | **Public Profile (Premium):** Public business page settings, social links, verified store badge. |
| 21 | `Screenshot 2026-11-11 190744.png` | 19:07:45 | 1917x934 | `/pages/business/support` | **Support & Help Desk:** Support ticketing system, contact WhatsApp link, FAQs. |
| 22 | `Screenshot 2026-11-11 190819.png` | 19:08:19 | 1918x957 | `/pages/business/whatsapp` | **WhatsApp Integration:** WhatsApp Cloud API status, automated message toggles for certificate links. |
| 23 | `Screenshot 2026-11-11 190834.png` | 19:08:34 | 1918x961 | `/pages/business/sms` | **Bulk SMS Broadcast:** SMS campaign composer, recipient groups (all customers, warranty holders), credit estimator. |
| 24 | `Screenshot 2026-11-11 190853.png` | 19:08:54 | 1912x961 | `/pages/business/cashiers` | **Cashiers Management:** Cashier accounts, phone numbers, assigned store branches, permissions toggle. |
| 25 | `Screenshot 2026-11-11 190916.png` | 19:09:16 | 1914x973 | `/pages/business/reviews` | **Customer Reviews:** Star ratings and textual customer feedback received via public verification certificates. |
| 26 | `Screenshot 2026-11-11 190934.png` | 19:09:34 | 1918x949 | `/pages/business/google-contacts` | **Google Contacts:** OAuth connection card, Google account sync trigger, imported contact counts. |
| 27 | `Screenshot 2026-11-11 191000.png` | 19:10:00 | 1918x946 | `/pages/business/google-contacts` | **Contact Mapping & Import:** Column mapping wizard for importing phone contacts into customer database. |
| 28 | `Screenshot 2026-11-11 191020.png` | 19:10:20 | 1918x954 | `/pages/business/customers` | **Customer Directory:** Directory table, phone numbers, customer regions, notes, total warranties issued. |
| 29 | `Screenshot 2026-11-11 191041.png` | 19:10:42 | 1918x952 | `/pages/business/customers` | **Customer Detail View:** Individual customer profile, active warranty certificates, linked sales. |
| 30 | `Screenshot 2026-11-11 191102.png` | 19:11:02 | 1918x961 | `/pages/business/stock-dashboard` | **Stock Dashboard (New):** Inventory overview, low stock alerts, stock value, quick stock in/out buttons. |
| 31 | `Screenshot 2026-11-11 191152.png` | 19:11:53 | 1918x946 | `/pages/business/invoices` | **Invoices & Sales:** Invoice list, payment status (Paid, Pending, Partial), PDF receipt generation. |
| 32 | `Screenshot 2026-11-11 191220.png` | 19:12:20 | 1918x952 | `/pages/business/warrants` | **Warranty Certificates List:** Warrant table, certificate number, product name, serial/IMEI, customer, expiry. |
| 33 | `Screenshot 2026-11-11 191235.png` | 19:12:35 | 1918x945 | `/pages/business/dashboard` | **Main Dashboard (Top):** Store switcher, quick action buttons (`New Warrant`, `New Sale`), credit badge. |
| 34 | `Screenshot 2026-11-11 191250.png` | 19:12:51 | 1918x963 | `/pages/business/dashboard` | **Main Dashboard (Metrics):** Metrics cards (Active Warrants, Expired Warrants, Today's Sales, Remaining Credits). |
| 35 | `Screenshot 2026-11-11 191317.png` | 19:13:17 | 1918x951 | `/pages/business/dashboard` | **Main Dashboard (Bottom):** Financial summary chart, recent warranty dispatches, zero credits alert modal. |

---

## 4. Inventory of Extracted Client-Side Assets (Class B)

| Asset Path | Type | Key Technical Evidence Disclosed |
| :--- | :--- | :--- |
| `pages/business/dashboard.html` | Production HTML Snapshot | Authoritative sidebar navigation structure, active store context meta tag (`meta[name="ew-store-context"]`), metric containers, modal IDs. |
| `login.html` | Production HTML Snapshot | Exact login form fields (`phone`, `password`), CSRF token meta header, primary branding colors (`#1E3675`, `#F8D800`), font imports (`Barlow`). |
| `assets/js/app.js` | Core JavaScript (1,347 lines) | Authoritative `EW.ajax` implementation, CSRF header handling (`X-CSRF-TOKEN`), store scope logic (`/api/context/active-store`), Tanzania regions list (31 regions), product auto-search logic. |
| `js/datatable.js` | Table UI Component (463 lines) | Table pagination (`perPage: 20`), server sorting, search debounce (400ms), column visibility persistence, mobile card transformation. |
| `js/import-wizard.js` | Import Component (224 lines) | Column mapping, CSV/Excel preview (`/api/imports/preview`), duplicate resolution policy, batch error feedback. |
| `manifest.php` | Web App Manifest | App Name (`Electronic Warrants`), short name (`eWarrants`), theme color (`#1E3675`), start URL (`/`), display mode (`standalone`). |

---

## 5. Inventory of Synthetic Reference Materials (Class C — Non-Authoritative)

The following files exist in the reference bundle but are **artificial artifacts** produced during earlier Antigravity tasks. They must **never** be assumed to match the real hosted backend:

- `api/auth/login.php`, `api/auth/register.php`, `api/auth/logout.php`
- `api/context/active-store.php`
- `api/customers/search.php`
- `api/notifications/state.php`
- `api/products/search.php`
- `api/warrants/create.php`, `api/warrants/list.php`
- `config/database.php`
- `data/ewarrant.sqlite`
- `includes/Auth.php`
- `router.php`, `start_server.bat`

---

## 6. Summary of Evidence Confidence

| Architecture Dimension | Confidence Level | Primary Evidence Basis | Notes |
| :--- | :--- | :--- | :--- |
| **Visual UI & Navigation** | **Very High (95%)** | 35 authentic screenshots + `dashboard.html` | Complete visual inventory of every web module and dialog. |
| **User Role Distinction** | **High (90%)** | `app.js` store context + screenshot headers | Clear distinction between `business_owner` and `cashier`. |
| **Client-Side Auth Contract** | **High (85%)** | `login.html` + `app.js` | Phone + password submission, CSRF header, JSON response format. |
| **Client-Side Notification Contract** | **Very High (95%)** | HAR 2 & 3 real HTTP requests and responses | Exact JSON schema verified for `/api/notifications/state`. |
| **Client-Side SMS Logs Contract** | **Very High (95%)** | HAR 3 real HTTP requests and responses | Exact JSON schema verified for `/api/sms/logs`. |
| **Production REST Endpoints (Full App)** | **Low-Medium (40%)** | Inferred from browser routes and prototype clues | Production REST documentation must be provided by the client backend engineering team. |
| **Session vs Token Lifecycle (Mobile)** | **Medium (50%)** | Web session cookies in HAR | Web uses PHP session cookies + CSRF; mobile requires stateless Bearer/JWT or API key tokens. |
