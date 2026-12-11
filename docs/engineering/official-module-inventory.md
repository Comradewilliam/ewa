# Official Business Module Inventory & Evidence Reconciliation

**Project:** eWarrant Native Android Application (Flutter)  
**Platform Reference:** [https://ewarrant.co.tz/](https://ewarrant.co.tz/)  
**Status:** Reconciled Engineering Baseline (Pre-Implementation)

> [!IMPORTANT]
> This inventory reconciles all findings across **Task 001/001.1 Discovery**, **Task 002A Owner Navigation Video (`Recording 2026-11-25 014140.mp4`)**, **35 Authentic Desktop Screenshots (2026-11-11)**, **3 Production HAR Captures (2026-11-11)**, and **Extracted Frontend JS/HTML References**. Generated PHP/SQLite prototype files in the reference bundle are **excluded as authoritative specifications**.

---

## 1. Evidence Classification Taxonomy

| Evidence Class | Authority | Definition |
|---|---|---|
| **PRODUCTION NETWORK CONFIRMED** | Highest | Verified in live HAR captures (`ewarrant.co.tz.har`, `ewarrant.co.tz2.har`, `ewarrant.co.tz3.har`) with exact HTTP method, URL, status, and response payload. |
| **VIDEO DIRECTLY OBSERVED** | High | Directly visible in frames of `Recording 2026-11-25 014140.mp4` (`00:00`–`08:19`). Proves web UI/routing behavior, **not** mobile REST API contracts. |
| **SCREENSHOT OBSERVED** | High | Directly visible in the 35 authentic 2026-11-11 desktop screenshots. |
| **FRONTEND SOURCE REFERENCE** | Medium-Low | Found in extracted client-side JavaScript/HTML (`assets/js/app.js`, `js/datatable.js`, `js/import-wizard.js`, `login.html`, `dashboard.html`). Unverified against backend APIs. |
| **INFERRED** | Low | Reasoned deduction from multiple consistent observations; must be verified before coding. |
| **UNKNOWN** | None | No observable evidence exists in available artifacts. |
| **REQUIRES CLIENT CONFIRMATION** | Gate | Must be answered or supplied by the project owner / backend engineering team before implementation. |

---

## 2. Evidence Reconciliation & Contradictions Resolved

Direct inspection of both the 2026-11-11 production screenshots and the 2026-11-25 owner video uncovered **six concrete discrepancies** in prior documentation. All discrepancies are preserved transparently below without guessing:

| # | Area | Prior Documentation Claim (Task 001 / 001.1) | Direct Visual / Source Verification (Nov 11 Screens & Nov 25 Video) | Reconciled Engineering Position |
|---|---|---|---|---|
| **R-01** | **Stock Dashboard, Public Profile & Stores States** | `evidence-register.md` and `screen-inventory.md` described Nov 11 Screenshots 30, 20, and 11 as showing an unlocked Stock Dashboard with low-stock alerts, unlocked Public Profile social links, and a populated Stores table. | Direct inspection of `Screenshot 2026-11-11 191102.png`, `190717.png`, and `190338.png` confirms **all three actually display the exact same locked/empty states** seen in the Nov 25 video (`Unlock Stock Dashboard for free`, `Subscription required`, `No stores yet. Add your first location.`). | Unlocked Stock Dashboard, unlocked Public Profile, and populated Multi-Store UIs are **`NOT VISIBLE` / `UNKNOWN`** in all authentic visuals and **`REQUIRES CLIENT CONFIRMATION`**. |
| **R-02** | **Cashier Permission Granularity** | `roles-and-permissions.md` treated Cashier access as coarse assumptions and described Screenshot 24 (`190853.png`) only as "assigned store badges, status toggles". | Both `Screenshot 2026-11-11 190853.png` (`SCREENSHOT OBSERVED`) and Video `02:02`–`02:36` (`VIDEO DIRECTLY OBSERVED`) show **23 granular per-cashier permission toggle switches**, including `Send Marketing Sms`, `Purchase Credits`, `View Financial Reports`, `View Activity Logs`, and `Manage Business Profile`. | Cashiers are governed by **23 configurable permission switches** (`VIDEO DIRECTLY OBSERVED` / `SCREENSHOT OBSERVED`). However, **how Cashier UI hides features and how the backend enforces these flags remain `UNKNOWN` / `REQUIRES CLIENT CONFIRMATION`**. |
| **R-03** | **Payment Gateway Identity** | `integrations-inventory.md` marked the payment gateway as "Gateway Unconfirmed". | Both `Screenshot 2026-11-11 190630.png` (`SCREENSHOT OBSERVED`) and Video `03:40`–`05:02` (`VIDEO DIRECTLY OBSERVED`) display **`Active provider: Selcom`** (`Selcom/TanQR`, M-Pesa, Tigo Pesa, Airtel Money, Halopesa, Card/Bank) and live USSD push (`Tunasubiri malipo`), logged in Activity as `"Selcom credit purchase..."`. | Selcom is visually confirmed on web (`VIDEO DIRECTLY OBSERVED` + `SCREENSHOT OBSERVED`). Exact mobile checkout API contract (STK Push vs WebView + Google Play rules) **`REQUIRES CLIENT CONFIRMATION`**. |
| **R-04** | **Warrant Report `ACTIVE` vs `EXPIRED` Counter Anomaly** | `Screenshot 2026-11-11 190444.png` showed `RECORDS: 1`, `ACTIVE: 1`, `EXPIRED: 0` on Nov 11 (expiry `11/18/2026`). | Video `05:14` on Nov 25 shows the **same single record** with row `Status: active`, `ACTIVE: 1`, **and** `EXPIRED: 1` simultaneously. | Likely caused by date-based expiry counter vs un-updated row `status` (`INFERRED`). Server-side expiry status transition logic **`REQUIRES CLIENT CONFIRMATION`**. |
| **R-05** | **Credit Ledger vs "50 Free Credits"** | Prototype `register.php` displayed "50 Free Credits" (already flagged as unverified in Task 001.1). | Video `03:44` (`Credit History`) shows initial account ledger entries `+1` (`adjustment`) and `-1` (`usage`) yielding `0` warrant credits and `1.00` SMS credit. | Dismiss "50 Free Credits" entirely. Initial starter credits/trial quotas are **`UNKNOWN` / `REQUIRES CLIENT CONFIRMATION`**. |
| **R-06** | **Additional Undocumented JS Reference & Sub-Modules** | `network-analysis.md` omitted `/api/commerce/catalog`; `business-module-inventory.md` collapsed 23+ sidebar screens into 14 modules without `Warrant Products` or multi-type Invoices. | `assets/js/app.js` line 486 references `/api/commerce/catalog` (`FRONTEND SOURCE REFERENCE`). Video `06:26` reveals hidden `Warrant Products` sidebar toggle; Video `07:10` & `01:08` reveal `Invoice/Receipt/Proforma` document types; Video `06:12` reveals `Merge Stores`. | Incorporated all **20 consolidated functional domains** (including conditional and gated modules) into this Official Module Inventory. |

---

## 3. Consolidated Business Module Inventory

### M01 — Authentication, Registration & Session Recovery
- **Business Purpose:** Authenticate existing Business Owners and Cashiers, onboard new Business Owners, and recover forgotten credentials.
- **User Roles:** Business Owner, Cashier / Employee (shared login screen; registration is Business Owner only).
- **Main Screens:** Login (`/login`), Business Owner Registration (`/register`), Forgot Password (`/forgot-password`).
- **Available Operations:** Login via phone number + password, toggle password visibility, register owner account (name, phone, business name, region, gender, password), password reset, logout.
- **Related Modules:** M02 (Dashboard), M09 (Cashiers), M16 (Activity Logs).
- **Known Dependencies:** Existing production backend user directory; mandatory internet.
- **Mobile Implementation Considerations:** Support TZ phone formatting, mask passwords, loading-locked submit button, provisional secure storage until auth token format (Bearer JWT vs cookie vs token) is confirmed.
- **Required Backend API Operations:** Mobile login/token exchange, owner registration, forgot-password flow, logout/token revocation, session/user profile + role + assigned store context retrieval.
- **Evidence Status:** Login & Logout UI **`VIDEO DIRECTLY OBSERVED`** & **`SCREENSHOT OBSERVED`**; `/api/auth/login` & `/api/auth/logout` **`FRONTEND SOURCE REFERENCE`**; Registration & Forgot Password **`SCREENSHOT OBSERVED`** & **`FRONTEND SOURCE REFERENCE`**; Mobile Auth Contract **`UNKNOWN` / `REQUIRES CLIENT CONFIRMATION`**.

### M02 — Executive Dashboard
- **Business Purpose:** Present real-time KPIs, credit balances, financial summary, and quick operational entry points scoped by date range and store.
- **User Roles:** Business Owner (global/branch), Cashier (scope/permissions **`REQUIRES CLIENT CONFIRMATION`**).
- **Main Screens:** Dashboard (`/pages/business/dashboard`).
- **Available Operations:** Date presets (`Today`, `Yesterday`, `This Month`, `Last Month`, `This Year`, `Last Year`, `All Time`), custom `from`/`to` range, store switcher, dismiss `Out of Credits` modal, trigger quick actions (`New Warrant`, `New Sale`, `Buy Credits`).
- **Related Modules:** M03 (Warrants), M05 (Stock Dashboard), M06 (Invoices/Sales), M13 (Credits), M15 (Reports).
- **Known Dependencies:** Notification state polling, store context, credit balances.
- **Mobile Implementation Considerations:** Replace desktop blocking `Out of Credits` modal on every date-filter reload with a non-blocking persistent banner/chip (`VIDEO INFERRED` UX improvement); compact horizontal date chips; bottom-sheet store selector.
- **Required Backend API Operations:** Fetch dashboard KPIs & financial summary by date range & store scope; set/persist active store scope; poll `/api/notifications/state`.
- **Evidence Status:** UI & date query params **`VIDEO DIRECTLY OBSERVED`** & **`SCREENSHOT OBSERVED`**; `/api/notifications/state` **`PRODUCTION NETWORK CONFIRMED`**; `/api/context/active-store` **`FRONTEND SOURCE REFERENCE`**; Dashboard JSON endpoint **`UNKNOWN`**.

### M03 — Warranty Certificates Lifecycle
- **Business Purpose:** Issue, browse, search, export, and manage digital warranty certificates.
- **User Roles:** Business Owner (full), Cashier (governed by `Create Warrant`, `View Warrants`, `Export Warrants` toggles — **`REQUIRES CLIENT CONFIRMATION`**).
- **Main Screens:** Warrants List (`/pages/business/warrants`), Create Warrant modal/page (`/pages/business/create-warrant` in `SCREENSHOT OBSERVED`/ref), Quick Sale / Import entry points.
- **Available Operations:** Filter by date range, search, sort, customize columns, view KPIs (`Warrants`, `Created`, `Active/Expired`, `Recorded Sales`, `Public Link Opens`), create warranty, view detail, edit, download PDF, export PNG, delete/void (`Screenshot 2026-11-11 191220.png`).
- **Related Modules:** M04 (Public Verification), M07 (Customers), M08 (Warrant Products), M11 (SMS/WhatsApp), M13 (Credits), M17 (Terms & Periods).
- **Known Dependencies:** Sufficient Warrant/Invoice credits (`> 0`); configured Warrant Periods & Default Terms; optional store scope; mandatory internet.
- **Mobile Implementation Considerations:** Card list instead of 13-column table; hardware camera barcode/IMEI scanner (`mobile_scanner`) with manual fallback; strict single-flight submit lock to prevent duplicate credit deduction; native PDF/PNG share sheet.
- **Required Backend API Operations:** Paginated list/filter/search warrants, get warrant detail, create warrant, update/void warrant, download PDF/PNG certificate, product & customer autocomplete search.
- **Evidence Status:** Warrants directory & 6 row action icons **`VIDEO DIRECTLY OBSERVED`** & **`SCREENSHOT OBSERVED`**; `/api/warrants/create`, `/api/products/search`, `/api/customers/search` **`FRONTEND SOURCE REFERENCE`**; Create modal/submission & auto-SMS dispatch end-to-end **`NOT VISIBLE`** / **`REQUIRES CLIENT CONFIRMATION`**; Exact REST payloads **`UNKNOWN`**.

### M04 — Public QR Warranty Verification
- **Business Purpose:** Allow any customer or inspector to verify certificate authenticity via QR code or hash link without logging in, and optionally submit a review.
- **User Roles:** Public Unauthenticated Service (no customer login app required — **`REQUIRES CLIENT CONFIRMATION`** on public review API).
- **Main Screens:** Public Verification View (`/{hash_code}` / `/verify` referenced in HAR 3 short link; **actual certificate verification screen was `NOT VISIBLE` in the navigation video**—`08:04` showed only a landing-page hero smartphone mockup, and `06:32` showed only the Business Settings review checkbox).
- **Available Operations:**
  - **Public URL/hash evidence:** HAR 3 SMS payload contains `https://ewarrant.co.tz/[REDACTED_HASH]` (`PRODUCTION NETWORK CONFIRMED`), and Warrants tracks `Public Link Opens`.
  - **Actual certificate verification UI:** **`NOT VISIBLE` / `UNKNOWN`** in video; requires live inspection and backend API confirmation.
  - **Proposed native camera scanning:** `PROPOSED MOBILE UX DESIGN` / `Client Confirmed` capability (`mobile_scanner` + manual hash/serial lookup).
  - **Public review submission:** Settings opt-in toggle (`Allow customers to review service on the public warrant page`) observed at `06:32`, and `Reviews` dashboard observed at `01:54`, but public review form UI & submission API are **`NOT VISIBLE` / `UNKNOWN`**.
- **Related Modules:** M03 (Warrants), M10 (Reviews), M17 (Business Settings & Terms).
- **Known Dependencies:** Unique certificate hash/URL; public read access.
- **Mobile Implementation Considerations:** Expose unauthenticated QR scanner & code lookup directly from the Login screen; support deep links (`ewarrant.co.tz/...`).
- **Required Backend API Operations:** Public unauthenticated certificate lookup by hash/serial; public review submission endpoint (if exposed outside web form).
- **Evidence Status:** Short link URL/hash & link-open tracking **`PRODUCTION NETWORK CONFIRMED`** (HAR 3) & **`VIDEO DIRECTLY OBSERVED`** (`Public Link Opens`, `{{verify_url}}`); Review opt-in checkbox **`VIDEO DIRECTLY OBSERVED`** (`06:32`); Actual verification screen, scanner workflow, review submit UI & APIs **`NOT VISIBLE` / `UNKNOWN`**.

### M05 — Stock Dashboard & Inventory Operations *(Entitlement-Gated)*
- **Business Purpose:** Manage inventory, stock-in/out, purchases, pre-purchases, sales, pending sales, returns, `Mkeka` sheets, expenses, and transfers.
- **User Roles:** Business Owner; Cashier permissions visible in `Cashiers` (`View Products`, `View Stock`, `Manage Stock Products`, `View Purchases`, `Approve Pre Purchases`, `View Sales`, `Create Sales`, `Create Returns`, `Manage Expenses`).
- **Main Screens:** Stock Dashboard (`/pages/business/stock-dashboard` — locked state observed; unlocked sub-views **`NOT VISIBLE`**).
- **Available Operations:** Visible locked-screen copy displays `"Unlock Stock Dashboard for free"` and `"Stock Dashboard ni bure – nunua credits mara moja tu"` (implying a one-time credit purchase unlocks access without subscription fees). Sub-modules referenced in UI copy/permissions: Stock & Sales Tracking, Tracking Returns, Pending Sales, Create Mkeka, Purchases, Pre-Purchases, Transfers, Expenses.
- **Related Modules:** M03 (Warrants), M06 (Invoices), M08 (Warrant Products), M13 (Credits), M18 (Stores).
- **Known Dependencies:** Exact backend unlock entitlement rule (minimum quantity, qualifying credit/package types, and whether adjustment credits qualify) is **`UNKNOWN / REQUIRES CLIENT CONFIRMATION`**. Do not invent or assume a mechanism beyond the visible UI copy.
- **Mobile Implementation Considerations:** Render entitlement gate with deep link to Credits until unlocked; modularize sub-features cleanly behind capability flags until unlocked live screens & APIs are inspected.
- **Required Backend API Operations:** Check Stock Dashboard entitlement flag; catalog/stock CRUD (`/api/commerce/catalog` **`FRONTEND SOURCE REFERENCE`**), purchases, pre-purchase approvals, sales, pending sales, returns, expenses, transfers.
- **Evidence Status:** Paywall & sub-module names **`VIDEO DIRECTLY OBSERVED`** & **`SCREENSHOT OBSERVED`**; Unlocked Stock UI **`NOT VISIBLE`**; All Stock APIs **`UNKNOWN` / `REQUIRES CLIENT CONFIRMATION`**.

### M06 — Invoices, Receipts, Proformas & Quick Sales
- **Business Purpose:** Issue and track commercial billing documents (Invoices, Receipts, Proformas) and record Quick Sales.
- **User Roles:** Business Owner; Cashier (governed by `Create Invoice`, `View Invoices`, `Export Invoices`, `View Sales`, `Create Sales` — **`REQUIRES CLIENT CONFIRMATION`**).
- **Main Screens:** Invoices (`/pages/business/invoices`), `+ New Document` modal/page (**`NOT VISIBLE`**), `Quick Sale` entry points on Dashboard & Warrants.
- **Available Operations:** Filter by document type & payment status, search/sort/columns, view KPIs (`Documents`, `Billed`, `Balance Due`, `Receipts`), create document, send customer/owner SMS notifications (`{{document_title}}`, `{{document_url}}` in `SMS Templates`).
- **Related Modules:** M03 (Warrants), M05 (Stock Dashboard), M07 (Customers), M11 (SMS), M13 (Credits — shared `Warrant/Invoice Credits`).
- **Known Dependencies:** Consumes Warrant/Invoice credits; configurable SMS templates (`Invoice/Receipt/Proforma`); optional past-sale days cap (`Maximum Past Sale Days` in Business Settings).
- **Mobile Implementation Considerations:** Card list with status chips (`Paid`, `Pending`, `Partial`), payment recording flow, PDF share sheet.
- **Required Backend API Operations:** List/filter/create/update/export documents, record quick sale, fetch document PDF.
- **Evidence Status:** List page, KPIs & document types **`VIDEO DIRECTLY OBSERVED`** & **`SCREENSHOT OBSERVED`**; Creation forms & APIs **`NOT VISIBLE` / `UNKNOWN`**.

### M07 — Customer Directory & CRM
- **Business Purpose:** Maintain centralized buyer profiles with contact info, notes, and linked warranty history.
- **User Roles:** Business Owner (full), Cashier (scope **`REQUIRES CLIENT CONFIRMATION`**).
- **Main Screens:** Customers (`/pages/business/customers`), `Add customer` modal (`01:32`), Customer Detail (`SCREENSHOT OBSERVED`).
- **Available Operations:** Search, sort, view (`eye`), edit (`pencil`), open `Add customer` modal (`Full name *`, `Phone *`, `Email`, `Notes` — closed without saving in video, so creation persistence was not tested), `Import`, `Export selected`, `Export all`. Helper copy states creating a warrant adds/updates a customer matched by phone number (`VIDEO DIRECTLY OBSERVED` UI copy).
- **Related Modules:** M03 (Warrants), M06 (Invoices), M08 (Google Contacts), M11 (Bulk SMS).
- **Known Dependencies:** Phone number deduplication key.
- **Mobile Implementation Considerations:** Tap-to-call / WhatsApp action buttons, quick-add during warrant creation, export via share sheet.
- **Required Backend API Operations:** Paginated search/list customers, `/api/customers/search` (**`FRONTEND SOURCE REFERENCE`**), create/update/view customer, import/export.
- **Evidence Status:** Table & `Add customer` modal open **`VIDEO DIRECTLY OBSERVED`**; Creation persistence **`NOT VISIBLE` / `UNKNOWN`**; Detail view **`SCREENSHOT OBSERVED`**; APIs **`UNKNOWN`**.

### M08 — Warrant Products Catalog *(Conditional Sidebar Module)*
- **Business Purpose:** Manage reusable product definitions for fast warrant & invoice autocomplete.
- **User Roles:** Business Owner; Cashier (`View Products` toggle observed).
- **Main Screens:** Conditional sidebar page controlled by `Show Warrant Products menu item in the sidebar` in `Business Settings` (`06:26`, unchecked/hidden by default).
- **Available Operations:** Autocomplete in Warrants/Invoices works regardless of sidebar visibility (`VIDEO DIRECTLY OBSERVED` text). Full catalog CRUD **`NOT VISIBLE`**.
- **Related Modules:** M03 (Warrants), M05 (Stock Dashboard), M06 (Invoices), M17 (Business Settings).
- **Known Dependencies:** Business Settings toggle.
- **Mobile Implementation Considerations:** Honor `Show Warrant Products` setting in mobile navigation/settings; expose search autocomplete in Warrant/Invoice forms.
- **Required Backend API Operations:** `/api/products/search` (**`FRONTEND SOURCE REFERENCE`**), product CRUD endpoints.
- **Evidence Status:** Dashboard product count (`1`) & sidebar visibility setting **`VIDEO DIRECTLY OBSERVED`**; Page UI & APIs **`NOT VISIBLE` / `UNKNOWN`**.

### M09 — Cashiers & Staff Management
- **Business Purpose:** Provision optional counter staff accounts, assign store locations, and configure 23 granular operational permissions.
- **User Roles:** Business Owner only (`Client Confirmed` / `VIDEO DIRECTLY OBSERVED`).
- **Main Screens:** Cashiers (`/pages/business/cashiers`), `+ Add Cashier` / Edit / Switch modals (**`NOT VISIBLE`**).
- **Available Operations:** Search/sort cashiers, toggle 23 permissions inline with instant persistence (`Permission updated` toast), add/edit/impersonate cashier.
- **Related Modules:** M01 (Auth), M16 (Activity Logs), M17 (Business Settings — buying price/profit visibility to cashiers), M18 (Stores).
- **Known Dependencies:** Store assignments; audit logging (`permission_updated`).
- **Mobile Implementation Considerations:** Replace dense desktop 23-switch table cell with grouped permission cards inside a Cashier Detail/Permissions bottom sheet or screen.
- **Required Backend API Operations:** List cashiers, create/update cashier, toggle/update permissions, assign stores, toggle status.
- **Evidence Status:** Table & 23 toggles on existing row **`VIDEO DIRECTLY OBSERVED`** & **`SCREENSHOT OBSERVED`**; Cashier creation persistence (`+ Add Cashier`) & Cashier login/enforcement **`NOT VISIBLE` / `REQUIRES CLIENT CONFIRMATION`**.

### M10 — Customer Reviews
- **Business Purpose:** Monitor 1–5 star ratings and follow-up flags submitted by customers via public warranty pages.
- **User Roles:** Business Owner; Cashier (`UNKNOWN`).
- **Main Screens:** Reviews (`/pages/business/reviews`).
- **Available Operations:** View `Average Rating`, `Reviews`, `Needs Follow-up`, `Contact Allowed` KPIs and review feed. Controlled via `Allow customers to review service on the public warrant page` in Business Settings (`06:32`).
- **Related Modules:** M04 (Public Verification), M17 (Business Settings).
- **Known Dependencies:** Customer review opt-in setting.
- **Mobile Implementation Considerations:** Card feed with follow-up indicator and direct contact trigger when `Contact Allowed`.
- **Required Backend API Operations:** List reviews & KPIs, mark follow-up resolved.
- **Evidence Status:** Page UI & setting dependency **`VIDEO DIRECTLY OBSERVED`** & **`SCREENSHOT OBSERVED`**; Populated rows & APIs **`NOT VISIBLE` / `UNKNOWN`**.

### M11 — Bulk SMS, Templates, Sender ID & Logs
- **Business Purpose:** Send targeted marketing SMS campaigns, customize automated transactional SMS templates, request custom 11-char Sender IDs, and audit dispatch delivery logs.
- **User Roles:** Business Owner; Cashier (per `Send Marketing Sms`, `View Sms Logs`, `Manage Sms Templates` switches — **`REQUIRES CLIENT CONFIRMATION`**).
- **Main Screens:** Bulk SMS (`/pages/business/sms` with 4 tabs: `Compose & Send`, `Campaigns`, `Message Logs`, `Buy SMS Credits`), SMS Templates (`/pages/business/sms-templates`), Sender ID (`/pages/business/sender-id`), SMS Logs (`/pages/business/sms-logs`).
- **Available Operations:** 3-step campaign composer (message/templates, `My Customers` / `Custom` recipients with `All` / `Gmail` / `Not Gmail` filters, preview & credit check), edit 4 template types with `{{variables}}` or reset to default, request Sender ID (locked until Warrant/SMS package purchased), view & search dispatch logs.
- **Related Modules:** M07 (Customers), M12 (Google Contacts), M13 (Credits), M17 (Business Settings).
- **Known Dependencies:** Separate SMS credit balance (`1.00` observed); Sender ID requires Warrant or SMS package; `{{variable}}` substitution backend; `GET /api/notifications/state` tracks `sender_id` unread replies.
- **Mobile Implementation Considerations:** Multi-step wizard stepper on mobile for Bulk SMS; collapsible preview/credit check bar; expandable cards for SMS Logs backed by verified `GET /api/sms/logs`.
- **Required Backend API Operations:** `GET /api/sms/logs` (**`PRODUCTION NETWORK CONFIRMED`**); send campaign, list campaigns, list/save/reset templates, submit/list Sender ID requests.
- **Evidence Status:** `GET /api/sms/logs` **`PRODUCTION NETWORK CONFIRMED`**; All 4 screens **`VIDEO DIRECTLY OBSERVED`** & **`SCREENSHOT OBSERVED`**; Mutation APIs **`UNKNOWN`**.

### M12 — Google Contacts Import
- **Business Purpose:** Connect a merchant's Google account (read-only) to import contacts into eWarrant Customers for Bulk SMS campaigns.
- **User Roles:** Business Owner (Cashier access **`UNKNOWN`**).
- **Main Screens:** Google Contacts (`/pages/business/google-contacts`).
- **Available Operations:** View connection status & imported count, trigger `Connect Google`, configure duplicate handling, import contacts, navigate to `Customers` or `Bulk SMS`.
- **Related Modules:** M07 (Customers), M11 (Bulk SMS), M17 (Business Settings shortcut).
- **Known Dependencies:** Google OAuth consent flow; duplicate-handling wizard (`import-wizard.js`).
- **Mobile Implementation Considerations:** Determine whether mobile opens server-driven Google OAuth in Custom Tab/WebView or displays sync status only (**`REQUIRES CLIENT CONFIRMATION`**; native `READ_CONTACTS` remains out of initial scope).
- **Required Backend API Operations:** Initiate/check Google OAuth status, preview/resolve duplicates (`/api/imports/preview` **`FRONTEND SOURCE REFERENCE`**), execute import.
- **Evidence Status:** UI **`VIDEO DIRECTLY OBSERVED`** & **`SCREENSHOT OBSERVED`**; `/api/imports/preview` **`FRONTEND SOURCE REFERENCE`**; OAuth flow & APIs **`NOT VISIBLE` / `UNKNOWN`**.

### M13 — Credits & Subscriptions (Selcom Billing)
- **Business Purpose:** Display Warrant/Invoice, SMS, and WhatsApp credit balances, purchase a-la-carte credits or bundled 1/6/12-month packages via Selcom, and track credit ledger history.
- **User Roles:** Business Owner; Cashier (`Purchase Credits` toggle observed — **`REQUIRES CLIENT CONFIRMATION`**).
- **Main Screens:** Credits (`/pages/business/credits`), Credit Packages (`/pages/business/subscriptions`), `Tunasubiri malipo` USSD push modal (`05:02`).
- **Available Operations:** Buy Warrant/Invoice credits (`70 TZS`/credit, min `100`), Buy WhatsApp credits (`100 TZS`/credit, min `100`), subscribe to 1-month (`19,000 TZS`), 6-month (`90,000 TZS`), or 12-month (`144,000 TZS`) bundles via Mobile Money (`M-Pesa`, `Tigo Pesa`, `Airtel Money`, `Halopesa`) or Card/Bank/TanQR; view `Credit History` ledger.
- **Related Modules:** M03 (Warrants), M05 (Stock Dashboard unlock), M06 (Invoices), M11 (Bulk SMS & Sender ID unlock), M14 (WhatsApp), M16 (Activity), M19 (Public Profile unlock).
- **Known Dependencies:** `Active provider: Selcom`; strict Tanzanian phone format validation (rejected `061...` at `04:38`, accepted `074...` at `05:02` — **`REQUIRES CLIENT CONFIRMATION`**); USSD push initiation modal (`Tunasubiri malipo`) observed at `05:02` and closed at `05:10` without completing payment (**payment completion & polling unverified**).
- **Mobile Implementation Considerations:** Selcom availability on the website does **not** establish permission to use it for purchases inside a Google Play distributed Android app. Must establish intended distribution channel (Play Store vs direct APK), whether in-app credit/package purchases are required, whether a consumption-only mobile app is acceptable, and applicable Google Play billing requirements/regional programs per [Google Play Payments Policy](https://support.google.com/googleplay/android-developer/answer/9858738) and [Alternative Billing / Payments Overview](https://support.google.com/googleplay/android-developer/answer/10281818) (**`REQUIRES CLIENT CONFIRMATION`**).
- **Required Backend API Operations:** Fetch balances & credit history, fetch packages/pricing, initiate Selcom USSD push / Card-Bank checkout, poll/verify payment completion status.
- **Evidence Status:** Pricing, Selcom provider, phone error & USSD **initiation** modal (`credit_purchase_initiated`) **`VIDEO DIRECTLY OBSERVED`** & **`SCREENSHOT OBSERVED`**; Payment completion, checkout APIs & completion callback **`NOT VISIBLE` / `UNKNOWN`**.

### M14 — WhatsApp Cloud API Channel
- **Business Purpose:** Enable optional WhatsApp warranty certificate notifications and view customer WhatsApp replies.
- **User Roles:** Business Owner; Cashier (`UNKNOWN`).
- **Main Screens:** WhatsApp (`/pages/business/whatsapp`).
- **Available Operations:** View WhatsApp credit balance, channel status (`Active`), template locale/key (`en / ewarrantenglish`), unit cost (`100 TZS`), search/refresh/filter `Customer Replies` (`RECEIVED`, `FROM`, `REPLY`, `WARRANT`, `SERIAL/IMEI`, `TYPE`). Fallback rule configured in `Business Settings`: `"WhatsApp-only attempts WhatsApp first and sends SMS if WhatsApp fails"`.
- **Related Modules:** M03 (Warrants), M13 (Credits), M17 (Business Settings).
- **Known Dependencies:** WhatsApp credit balance (`> 0`).
- **Mobile Implementation Considerations:** Clean status header card + reply inbox cards + deep link to Warrant detail.
- **Required Backend API Operations:** Fetch WhatsApp channel status/credits, fetch paginated customer replies.
- **Evidence Status:** Page UI & settings fallback note **`VIDEO DIRECTLY OBSERVED`** & **`SCREENSHOT OBSERVED`**; APIs **`UNKNOWN`**.

### M15 — Warrant Reports & Analytics
- **Business Purpose:** Provide date-filtered tabular export (`CSV`) and analytical breakdowns across products, stores, regions, demographics, credit flows, and monthly trends.
- **User Roles:** Business Owner; Cashier (`View Financial Reports` toggle observed — **`REQUIRES CLIENT CONFIRMATION`**).
- **Main Screens:** Reports (`/pages/business/reports`).
- **Available Operations:** Date presets (`Today`, `Last 7 Days`, `Last 30 Days`, `This Year`) + custom range, `Export CSV`, inspect 16-column `Warrant Detail Report`, review 7 analytical widgets (`Top Warrant Products`, `Gender Analysis`, `Customer Type`, `Store Performance`, `Region Analysis`, `Warrant Credit Flow`, `Monthly Warrant Trend`).
- **Related Modules:** M02 (Dashboard), M03 (Warrants), M13 (Credits), M18 (Stores).
- **Known Dependencies:** Warranty issuance and credit ledger data; note `ACTIVE` vs `EXPIRED` counter discrepancy (`R-04`).
- **Mobile Implementation Considerations:** Charts using `fl_chart`, horizontal summary KPIs, collapsible data sections, native share for CSV export.
- **Required Backend API Operations:** Fetch aggregated report metrics + detail records by date/store filters, export CSV.
- **Evidence Status:** Full UI & metrics **`VIDEO DIRECTLY OBSERVED`** & **`SCREENSHOT OBSERVED`**; APIs **`UNKNOWN`**.

### M16 — Activity Audit Logs / Special Notifications
- **Business Purpose:** Display a chronological audit log of sensitive business operations and authentication events (server-side log immutability cannot be verified from the UI).
- **User Roles:** Business Owner; Cashier (`View Activity Logs` toggle observed — **`REQUIRES CLIENT CONFIRMATION`**).
- **Main Screens:** Activity (`/pages/business/activity` — titled `Special Notifications`).
- **Available Operations:** View `Date`, `User`, `Action` (`login`, `logout`, `permission_updated`, `credit_purchase_initiated`), and `Description`.
- **Related Modules:** M01 (Auth), M09 (Cashiers), M13 (Credits).
- **Known Dependencies:** Server-side event logging.
- **Mobile Implementation Considerations:** Filterable timeline feed; fix desktop cross-link anomaly (`<- Back to Stock Dashboard` button when Stock Dashboard is locked).
- **Required Backend API Operations:** Fetch paginated activity logs.
- **Evidence Status:** Live audit events matching video actions **`VIDEO DIRECTLY OBSERVED`** & **`SCREENSHOT OBSERVED`**; API **`UNKNOWN`**.

### M17 — Business Settings, Terms & Periods
- **Business Purpose:** Configure global merchant profile, logo, notification preferences, cashier financial visibility, default warranty terms, and selectable warranty durations.
- **User Roles:** Business Owner; Cashier (`Manage Business Profile`, `Manage Warranty Terms` toggles observed — **`REQUIRES CLIENT CONFIRMATION`**).
- **Main Screens:** Business Settings (`/pages/business/profile`), Warrant Terms (`/pages/business/terms`), Warrant Periods (`/pages/business/warrant-periods`).
- **Available Operations:** Edit name/phone/SMS notification number/email/address/logo; toggle default sale recording, `Warrant Products` sidebar visibility, cashier buying-price & profit visibility, warranty card business-name display, public review opt-in; set `Maximum Past Sale Days` (default `3`, `-1` off); set notification channel & recipient rule (`Admin and Client`, `2 SMS segments` note); rich-text edit default terms; add/delete preset & custom warranty periods.
- **Related Modules:** M03 (Warrants), M06 (Invoices), M08 (Warrant Products), M09 (Cashiers), M10 (Reviews), M11 (SMS), M14 (WhatsApp).
- **Known Dependencies:** Logo upload storage (max file rules), default values consumed by warrant/invoice workflows.
- **Mobile Implementation Considerations:** Group settings into logical Preference sections; use lightweight rich-text or markdown/HTML editor for Warrant Terms.
- **Required Backend API Operations:** Get/update business profile & settings, upload business logo, get/update terms, list/add/delete periods.
- **Evidence Status:** All 3 screens & every setting field **`VIDEO DIRECTLY OBSERVED`** & **`SCREENSHOT OBSERVED`**; APIs **`UNKNOWN`**.

### M18 — Multi-Store & Branch Management
- **Business Purpose:** Configure physical store branches, per-store warranty branding/logos, and merge legacy/source stores into a destination store.
- **User Roles:** Business Owner (creation/merging); Cashier (branch-scoped assignment — **`REQUIRES CLIENT CONFIRMATION`**).
- **Main Screens:** Stores (`/pages/business/stores`), `Add Store` modal (`06:02`), `Merge Stores` modal (`06:12`).
- **Available Operations:** Open `Add Store` modal (`Name *`, `Phone`, `Address`, `Active`, `Use store name and logo on warrants`, `Store Logo` PNG max 2 MB, `Sort order`) and `Merge Stores` modal (source, destination, type `MERGE` confirmation; copy explains migration of transactions, stock rows, warrants, invoices, sales, purchases, returns, expenses, SMS logs, and cashier assignments) — **both modals were opened and closed without submitting in the video**, so store creation and merge execution were not observed. Without stores, business operates as single location (`VIDEO DIRECTLY OBSERVED`).
- **Related Modules:** M02 (Dashboard switcher), M03 (Warrants), M05 (Stock), M09 (Cashiers), M15 (Reports).
- **Known Dependencies:** Active store context across session.
- **Mobile Implementation Considerations:** Top bar store selector chip when `stores.length > 0`; lock selector if single-store cashier; safeguard `Merge Stores` with explicit warning and typed confirmation.
- **Required Backend API Operations:** List/create/update stores, upload store logo, merge stores, switch active store context (`/api/context/active-store` **`FRONTEND SOURCE REFERENCE`**).
- **Evidence Status:** Empty state & opening both modals **`VIDEO DIRECTLY OBSERVED`**; Store creation/merge persistence, populated multi-store UI & APIs **`NOT VISIBLE` / `UNKNOWN`**.

### M19 — Public Business Profile *(Entitlement-Gated Premium)*
- **Business Purpose:** Provide a public-facing business profile unlocked via active subscription packages.
- **User Roles:** Business Owner (`Subscription required` gate).
- **Main Screens:** Public Profile (`/pages/business/public-profile` — locked state observed; unlocked screen **`NOT VISIBLE`**).
- **Available Operations:** Displays lock screen with `View Packages` shortcut until 1, 6, or 12-month subscription is active.
- **Related Modules:** M13 (Credit Packages).
- **Known Dependencies:** Active subscription entitlement.
- **Mobile Implementation Considerations:** Render entitlement gate cleanly until unlocked UI and API specs are supplied.
- **Required Backend API Operations:** Check subscription entitlement, get/update public profile settings.
- **Evidence Status:** Paywall **`VIDEO DIRECTLY OBSERVED`** & **`SCREENSHOT OBSERVED`**; Unlocked settings & APIs **`NOT VISIBLE` / `UNKNOWN`**.

### M20 — In-App Support Chat
- **Business Purpose:** Provide direct two-way messaging between merchants and the eWarrant support team.
- **User Roles:** Business Owner (Cashier access **`UNKNOWN`**).
- **Main Screens:** Support (`/pages/business/support`).
- **Available Operations:** View support conversation list and historical thread messages (showing static double-check icons in `03:22` UI; live delivery/read receipt updates and message sending were not executed in the video). Unread count monitored via `/api/notifications/state` (`notifications.support.unread`).
- **Related Modules:** M02 (Dashboard/Notification badge).
- **Known Dependencies:** Notification polling endpoint.
- **Mobile Implementation Considerations:** Native chat list & keyboard-aware message composer; tap notification badge to open Support.
- **Required Backend API Operations:** `/api/notifications/state` (**`PRODUCTION NETWORK CONFIRMED`**); fetch support threads/messages, send support message.
- **Evidence Status:** Unread state payload **`PRODUCTION NETWORK CONFIRMED`**; Historical chat UI **`VIDEO DIRECTLY OBSERVED`** & **`SCREENSHOT OBSERVED`**; Message send & delivery/read receipt APIs **`NOT VISIBLE` / `UNKNOWN`**.
