# Functional Requirements Specification (Pre-Implementation Baseline)

**Project:** eWarrant Native Android Application (Flutter)  
**Target Platform:** Android (`ewarrant.co.tz` production backend)

> [!NOTE]
> Functional requirements below consolidate confirmed business directives, HAR-verified behavior, and visual/video observations. Items tagged `[UNVERIFIED API / REQUIRES CLIENT CONFIRMATION]` cannot be wired to production until official backend documentation is supplied.

---

## 1. Confirmed Platform & Scope Constraints (`CLIENT CONFIRMED`)

1. **Native Android via Flutter (Dart 3.x):** Dedicated mobile client reusing the existing production eWarrant backend and shared database.
2. **Existing Accounts Work Directly:** Existing Business Owner and Cashier accounts created on the website must sign in directly without data migration.
3. **Mandatory Internet Connectivity:** Online-only architecture. No local SQLite/Hive offline business store or deferred background sync queue is required or permitted.
4. **No Separate Customer App:** Customers do not log in; public warranty verification remains an unauthenticated public service.
5. **Initial Scope Exclusions:** Biometric login, Bluetooth ESC/POS thermal printing, Firebase Cloud Messaging (FCM), and Android `READ_CONTACTS` access are **out of initial MVP scope** (optional future enhancements).

---

## 2. Reconciled Functional Requirements by Domain

### 2.1 Authentication & Unauthenticated Entry (`FR-AUTH`)
| ID | Requirement Description | Roles | Evidence Status | Verification / API Dependency |
|---|---|---|---|---|
| **FR-AUTH-01** | Users must sign in with Tanzanian phone number and password (with show/hide toggle and loading indicator). | Owner, Cashier | `VIDEO DIRECTLY OBSERVED` / `SCREENSHOT OBSERVED` | **BLOCKED:** Mobile auth contract (`UNKNOWN`). |
| **FR-AUTH-02** | Business Owner registration must capture full name, phone, business name, region, gender, and password (min 6 chars). | Owner | `SCREENSHOT OBSERVED` / `FRONTEND SOURCE REFERENCE` | Mobile registration endpoint **`UNKNOWN`**. |
| **FR-AUTH-03** | Forgot-password flow via phone number must be accessible from Login. | Owner, Cashier | `SCREENSHOT OBSERVED` | Reset OTP/SMS flow **`NOT VISIBLE` / `UNKNOWN`**. |
| **FR-AUTH-04** | Logging out must clear local secure credentials and invalidate server session/token, returning to Login. | Owner, Cashier | `VIDEO DIRECTLY OBSERVED` | Logout API **`UNKNOWN`**. |
| **FR-AUTH-05** | Define and implement handling for `401 Unauthorized` responses (session expiry, token refresh if supported, reauthentication, and credential clearing) according to the official authentication contract. | Owner, Cashier | `PRODUCTION NETWORK CONFIRMED` (HAR 1 shows `GET /api/notifications/state` returning `401` unauthenticated and `200` authenticated) | HAR 1 does not establish that every `401` is an expired mobile session; expiry, refresh, and re-auth rules **`REQUIRES CLIENT CONFIRMATION`**. |

### 2.2 Public Warranty Verification (`FR-VER`)
| ID | Requirement Description | Roles | Evidence Status | Verification / API Dependency |
|---|---|---|---|---|
| **FR-VER-01** | Provide an unauthenticated Public Verify entry point directly from the Login screen (and via deep links to `ewarrant.co.tz/...`). | Public, Owner, Cashier | `Client Confirmed` (entry concept) / `PRODUCTION NETWORK CONFIRMED` (HAR 3 public URL/hash format) | Public certificate verification UI was **`NOT VISIBLE`** in video; public JSON verification endpoint **`UNKNOWN`**. |
| **FR-VER-02** | Support proposed native camera QR scanning (`mobile_scanner`) plus manual entry of verification code/hash or serial/IMEI. | Public, Owner, Cashier | `Client Confirmed` / `PROPOSED MOBILE UX DESIGN` *(landing page hero at `08:04` is marketing mockup only; scanner **`NOT VISIBLE`**)* | Camera permission + fallback text input; actual backend lookup contract **`UNKNOWN`**. |
| **FR-VER-03** | Display verified merchant branding, certificate status (`Active`/`Expired`), product, serial/IMEI, customer details (as returned by server), dates, and warranty terms; support public review submission if business allows it and an API exists. | Public | `SCREENSHOT OBSERVED` (settings/reviews) / `NOT VISIBLE` (public certificate card & review form; `06:32` showed Business Settings toggle only) | Public certificate detail UI & review submission API **`UNKNOWN` / `REQUIRES CLIENT CONFIRMATION`**. |

### 2.3 Executive Dashboard & Multi-Store Context (`FR-DASH`)
| ID | Requirement Description | Roles | Evidence Status | Verification / API Dependency |
|---|---|---|---|---|
| **FR-DASH-01** | Display warranty KPIs (`Warrants`, `Active`), credit balances (`SMS Credits`, `Warrant Credits`, WhatsApp alert when `0`), `Financial Summary`, `Quick Actions`, and `Business Info`. | Owner, Cashier (scoped) | `VIDEO DIRECTLY OBSERVED` / `SCREENSHOT OBSERVED` | Dashboard metrics JSON API **`UNKNOWN`**. |
| **FR-DASH-02** | Filter dashboard metrics by preset periods (`Today`, `Yesterday`, `This Month`, `Last Month`, `This Year`, `Last Year`, `All Time`) and custom `From`/`To` dates. | Owner, Cashier (scoped) | `VIDEO DIRECTLY OBSERVED` (`00:20`) | Query parameter contract **`UNKNOWN`**. |
| **FR-DASH-03** | Provide Store/Branch context switching (`All stores` or specific branch for Owners/multi-store Cashiers; locked for single-store Cashiers). | Owner, Cashier | `FRONTEND SOURCE REFERENCE` (`app.js`) | `/api/context/active-store` or header-based store scoping **`REQUIRES CLIENT CONFIRMATION`**. |
| **FR-DASH-04** | Surface zero/low warrant credit warnings cleanly without infinitely blocking date-filter interactions. | Owner, Cashier | `VIDEO DIRECTLY OBSERVED` (`00:06`, `00:20`) | UX refinement over web modal reload behavior (`INFERRED`). |
| **FR-DASH-05** | Poll `GET /api/notifications/state` periodically while authenticated in foreground to display unread `support` and `sender_id` badges. | Owner (Cashier **`UNKNOWN`**) | `PRODUCTION NETWORK CONFIRMED` (HAR 1, 2, 3) | Confirm whether `cashier` role receives `notifications` keys (`REQUIRES CLIENT CONFIRMATION`). |

### 2.4 Warrant Certificates Management (`FR-WAR`)
| ID | Requirement Description | Roles | Evidence Status | Verification / API Dependency |
|---|---|---|---|---|
| **FR-WAR-01** | Browse, search, sort, and date-filter warranty certificates (`Today`..`All Time`, custom range), viewing counts (`Warrants`, `Created`, `Active`, `Expired`, `Recorded Sales`, `Public Link Opens`). | Owner, Cashier (`View Warrants`) | `VIDEO DIRECTLY OBSERVED` / `SCREENSHOT OBSERVED` | List & metrics API **`UNKNOWN`**. |
| **FR-WAR-02** | Issue new warranty certificate with product lookup/autocomplete, price, quantity, serial/IMEI (proposed camera barcode/QR scan + manual input), customer phone/name/region lookup, period selection, default/custom terms, and optional notes. | Owner, Cashier (`Create Warrant`) | `SCREENSHOT OBSERVED` / `FRONTEND SOURCE REFERENCE` *(create form & end-to-end issuance **`NOT VISIBLE`** in video)* | Warrant create modal **`NOT VISIBLE` in video**; `/api/warrants/create` and automatic SMS/WhatsApp dispatch **`UNKNOWN` / `REQUIRES CLIENT CONFIRMATION`**. |
| **FR-WAR-03** | Prevent duplicate warrant submission on flaky cellular connections via button lock, loading state, and zero retry on mutation POSTs. | Owner, Cashier | `Client Confirmed` (Online-only hygiene) | Server idempotency key support **`REQUIRES CLIENT CONFIRMATION`**. |
| **FR-WAR-04** | Execute per-warrant actions observed on desktop rows (`View`, `Edit`, `Download PDF`, `Export PNG`, `Share/Link`, `Delete/Void`) where authorized. | Owner, Cashier (per toggles) | `SCREENSHOT OBSERVED` (`191220.png`) | Individual action APIs & delete/void permissions **`UNKNOWN`**. |

### 2.5 Stock & Inventory (`FR-INV` — Entitlement-Gated)
| ID | Requirement Description | Roles | Evidence Status | Verification / API Dependency |
|---|---|---|---|---|
| **FR-INV-01** | Check account entitlement for Stock Dashboard. If locked, display the observed unlock prompt (`Unlock Stock Dashboard for free` / promo copy) with a navigation CTA to `Credits`. | Owner, Cashier (`View Stock`) | `VIDEO DIRECTLY OBSERVED` (`00:52`, locked state & visible copy only) / `SCREENSHOT OBSERVED` | Visible copy implies a one-time credit purchase unlocks access, but the complete backend entitlement rule (qualifying credit/package types, minimum quantity, and entitlement flag) is **`UNKNOWN` / `REQUIRES CLIENT CONFIRMATION`**. |
| **FR-INV-02** | Once unlocked and documented, support Stock & Sales Tracking, Purchases, Pre-Purchase Approvals, Pending Sales, Returns, `Mkeka`, Transfers, and Expenses gated by respective Cashier permissions. | Owner, Cashier (per 8 stock/sales switches) | `VIDEO DIRECTLY OBSERVED` (Banners & Cashier toggles) | **BLOCKED:** Unlocked UI **`NOT VISIBLE`**; `/api/commerce/catalog` only JS reference; all Stock APIs **`UNKNOWN`**. |

### 2.6 Invoices, Documents & Quick Sales (`FR-INVCE`)
| ID | Requirement Description | Roles | Evidence Status | Verification / API Dependency |
|---|---|---|---|---|
| **FR-INVCE-01** | View KPIs (`Documents`, `Billed`, `Balance Due`, `Receipts`), filter by document type (`Invoice`, `Receipt`, `Proforma`) and status, and search documents. | Owner, Cashier (`View Invoices`) | `VIDEO DIRECTLY OBSERVED` (`01:08`) / `SCREENSHOT OBSERVED` | Invoices list API **`UNKNOWN`**. |
| **FR-INVCE-02** | Create new document (`+ New Document`) and record `Quick Sale`, respecting `Maximum Past Sale Days` and export/share capabilities. | Owner, Cashier (`Create Invoice`, `Create Sales`, `Export Invoices`) | `VIDEO DIRECTLY OBSERVED` (`00:38`, `01:08`, `06:28`) | Document creation & Quick Sale flows **`NOT VISIBLE` / `UNKNOWN`**. |

### 2.7 Customers, Products & Reviews (`FR-CUST`)
| ID | Requirement Description | Roles | Evidence Status | Verification / API Dependency |
|---|---|---|---|---|
| **FR-CUST-01** | Browse, search, add (`Full name *`, `Phone *`, `Email`, `Notes`), view (including warrant history), and edit customer directory records, reflecting auto-upsert copy on warrant creation. | Owner, Cashier (`UNKNOWN`) | `VIDEO DIRECTLY OBSERVED` (`01:14`–`01:36`; `+ Add customer` modal opened and closed without saving) / `SCREENSHOT OBSERVED` | `/api/customers/search` **`FRONTEND SOURCE REFERENCE`**; customer creation persistence & CRUD APIs **`UNKNOWN`**. |
| **FR-CUST-02** | Expose `Google Contacts` connection status, duplicate handling, and Bulk SMS link workflow (`Connect Google` OAuth behavior pending mobile design confirmation). | Owner | `VIDEO DIRECTLY OBSERVED` (`01:40`) / `SCREENSHOT OBSERVED` | `/api/imports/preview` **`FRONTEND SOURCE REFERENCE`**; OAuth backend contract **`REQUIRES CLIENT CONFIRMATION`**. |
| **FR-CUST-03** | Conditionally expose `Warrant Products` catalog management when `Show Warrant Products menu item in the sidebar` is enabled in Business Settings, while keeping product autocomplete active everywhere. | Owner, Cashier (`View Products`) | `VIDEO DIRECTLY OBSERVED` (`06:26`) | Page UI **`NOT VISIBLE`**; `/api/products/search` **`FRONTEND SOURCE REFERENCE`**. |
| **FR-CUST-04** | Display `Customer Reviews` metrics and review items submitted from public warranty cards. | Owner (Cashier `UNKNOWN`) | `VIDEO DIRECTLY OBSERVED` (`01:54`) / `SCREENSHOT OBSERVED` | Reviews API **`UNKNOWN`**. |

### 2.8 Cashiers & Multi-Store Management (`FR-STAFF`, `FR-STORE`)
| ID | Requirement Description | Roles | Evidence Status | Verification / API Dependency |
|---|---|---|---|---|
| **FR-STAFF-01** | List, search, create, edit, and configure **23 granular permissions** for optional Cashiers with instant feedback. | Owner only | `VIDEO DIRECTLY OBSERVED` (`02:02`–`02:36`, permission toggle on existing row only; `+ Add Cashier` flow & Cashier login **`NOT VISIBLE`**) / `SCREENSHOT OBSERVED` | Cashier creation persistence, Cashier login UX, & permission APIs **`UNKNOWN`**. |
| **FR-STORE-01** | Manage physical stores (`Add Store` with branding/logo PNG max 2 MB & sort order; `Merge Stores` requiring `MERGE` typed confirmation). | Owner only | `VIDEO DIRECTLY OBSERVED` (`05:50`–`06:20`, modals opened and closed without submitting) | Store creation persistence, merge execution, & Store APIs **`UNKNOWN`**. |

### 2.9 Messaging & Communications (`FR-MSG`)
| ID | Requirement Description | Roles | Evidence Status | Verification / API Dependency |
|---|---|---|---|---|
| **FR-MSG-01** | Compose & send Bulk SMS campaigns (3-step flow: Message/Templates, Recipients from Customers/Gmail filters/Custom numbers, Preview & Credit safety check) plus view `Campaigns` and `Message Logs`. | Owner, Cashier (`Send Marketing Sms`) | `VIDEO DIRECTLY OBSERVED` (`02:38`–`02:56`) | Campaign send & list APIs **`UNKNOWN`**. |
| **FR-MSG-02** | View WhatsApp Cloud API balance, channel status, rate (`100 TZS`), and searchable `Customer Replies`. | Owner (Cashier `UNKNOWN`) | `VIDEO DIRECTLY OBSERVED` (`02:58`) | WhatsApp replies API **`UNKNOWN`**. |
| **FR-MSG-03** | Manage 4 `SMS Templates` with `{{variable}}` tokens and `Reset to Default`; request 11-char `Sender ID` (respecting credit/package lock); inspect paginated `SMS Logs`. | Owner, Cashier (per toggles) | `PRODUCTION NETWORK CONFIRMED` (`GET /api/sms/logs`) & `VIDEO DIRECTLY OBSERVED` | Mutation APIs **`UNKNOWN`**; `GET /api/sms/logs` verified in HAR 3. |
| **FR-MSG-04** | Access two-pane `Support` chat with support agents, synced with notification badge state. | Owner (Cashier `UNKNOWN`) | `VIDEO DIRECTLY OBSERVED` (`03:22`, historical thread UI with static double-check icons; sending/receipt updates not executed) / `PRODUCTION NETWORK CONFIRMED` (`notifications.support`) | Support threads, message send, and delivery/read receipt update APIs **`UNKNOWN`**. |

### 2.10 Billing, Reports, Audit & Settings (`FR-BILL`, `FR-REP`, `FR-SET`)
| ID | Requirement Description | Roles | Evidence Status | Verification / API Dependency |
|---|---|---|---|---|
| **FR-BILL-01** | Display Warrant/Invoice, SMS, and WhatsApp balances, `Credit History`, and Selcom payment initiation (`Mobile Money` USSD push / `Card, Bank, TanQR`) for top-ups and 1/6/12-month packages, **subject to distribution channel and Google Play billing policy compliance**. | Owner, Cashier (`Purchase Credits`) | `VIDEO DIRECTLY OBSERVED` (`03:40`–`05:10`, USSD initiation modal shown and closed without payment completion) | Selcom API, payment completion status, TZ phone validation regex (`06x` vs `07x`), & Google Play billing policy (`answer/9858738`, `answer/10281818`) **`REQUIRES CLIENT CONFIRMATION`**. |
| **FR-REP-01** | Display `Warrant Reports` with date filters, CSV export, 16-column detail records, and 7 analytics widgets. | Owner, Cashier (`View Financial Reports`) | `VIDEO DIRECTLY OBSERVED` (`05:14`–`05:38`) | Reports & CSV export APIs **`UNKNOWN`**; resolve `ACTIVE`/`EXPIRED` counter anomaly. |
| **FR-SET-01** | Display `Activity` audit logs (`login`, `logout`, `permission_updated`, `credit_purchase_initiated`, etc.). | Owner, Cashier (`View Activity Logs`) | `VIDEO DIRECTLY OBSERVED` (`05:40`) | Activity logs API **`UNKNOWN`**. |
| **FR-SET-02** | Manage `Business Settings` (profile, logo, notification defaults, past-sale days, cashier financial visibility flags, sidebar flags), `Warrant Terms`, `Warrant Periods`, and entitlement-gated `Public Profile`. | Owner, Cashier (per toggles) | `VIDEO DIRECTLY OBSERVED` (`03:30`, `06:26`–`07:02`) | Settings, Terms, Periods, and Public Profile APIs **`UNKNOWN`**. |

### 2.11 Mandatory Online Network & Quality Requirements (`FR-NET`)
1. **No Offline Mode & Connectivity vs. Backend Reachability:** Distinguish network interface availability (`connectivity_plus`, e.g., Wi-Fi/cellular connected) from actual internet and eWarrant backend reachability. Do **not** treat `connectivity_plus` as proof that the eWarrant API is reachable (captive portals, upstream outages, DNS failures, or server downtime can still occur). Present an explicit connectivity/offline status bar when no network interface is available, and implement real API network-error handling (timeouts, DNS/socket errors, HTTP `5xx`) plus appropriate backend reachability checks (`Client Confirmed` online-only constraint).
2. **Safe Retry & Idempotency:** Automatically retry only transient network failures on idempotent `GET` requests; **never** auto-retry `POST`/`PUT`/`PATCH`/`DELETE` transactions (`Warrants`, `Sales`, `Payments`, `Bulk SMS`) (`Client Confirmed` / Architecture constraint).
3. **Resilient Loading & Error States:** Every network view must handle Loading, Empty, Validation Error (field-level + toast), Auth Error (`401` — session expiry, refresh, reauthentication, and credential clearing governed by the official auth contract), Access Denial (`403` — do not assume `403` distinguishes Cashier permission denial from entitlement restriction unless the backend provides distinguishable error codes), and Retry actions.
