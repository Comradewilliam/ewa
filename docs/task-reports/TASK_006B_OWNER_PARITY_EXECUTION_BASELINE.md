# TASK 006B — GITHUB IMPLEMENTATION BASELINE & COMPLETE OWNER FEATURE PARITY EXECUTION PLAN

- **Project:** eWarrant Native Android Application (`ewarrant_mobile`)
- **Repository:** `Comradewilliam/ewa`
- **Active Branch:** `feature/flutter-foundation`
- **Verified Branch HEAD:** `bffa736a70d171ea32ea90ce8f50d0d67dfb4e91`
- **Baseline Date:** `2026-12-14`
- **Product Mandate:** Complete Business Owner functional parity between eWarrant Web (`https://ewarrant.co.tz`) and the Native Android App (Google Play distribution), while preserving strict backend-enforced Cashier permissions and production safety.
- **Task Scope:** Reconciliation, baseline audit, and execution roadmap only. Zero Flutter code, dependencies, API contracts, or reference files modified.

---

## 1. Executive Summary

This document establishes the authoritative engineering baseline and phased execution plan to bring `ewarrant_mobile` from its hardened authentication foundation to **complete Business Owner functional parity** with the eWarrant web platform.

### Verified Baseline Snapshot (`CONFIRMED`)
- **Foundation & Security:** Production-grade Flutter architecture (`Riverpod 3.5`, `Dio 5.11`, `GoRouter 18.2`, `FlutterSecureStorage 11.2`, `ConnectivityPlus 7.3`), hardened across Tasks 005A–005D and 006A–006A-R3 (`97/97` automated unit/widget tests passing; `flutter analyze` reports `0` issues; official eWarrant Android branding and splash verified on Pixel 7a).
- **Actual Business Feature Parity Today:** Only **5** Owner actions are implemented in Flutter (`POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout`, `GET /context` + `GET /me` read-only display, and viewing `Context.stores` in summary). All **10** business feature directories under `lib/features/` (`cashiers`, `credits`, `customers`, `inventory`, `invoices`, `notifications`, `reports`, `sales`, `stores`, `warrants`) contain **only `.gitkeep` placeholders**, and 4 of 5 bottom-navigation tabs in `OwnerDashboardShell` render `_DeferredSectionPlaceholder`.
- **Total Scope Identified:** **26 Business Owner modules** comprising **114 individually evidenced Owner actions**.
- **API & Web-Session Reality:** The live `eWarrant Mobile API v1.0.0` (`https://ewarrant.co.tz/api/v1/openapi`) exposes **31 operations** across **28 paths** and **19 tags**, plus `POST /auth/web-session` covering **40 web modules** (client-approved interim handoff for modules without native APIs). Native CRUD/detail/export gaps remain across **12** backend extension groups (`EXT-01`–`EXT-12`), plus **10** untyped `SuccessResponse` operations and **13** untyped `ListData.items` endpoints.
- **Immediate Next Priority Task:** **`TASK 006C` (Milestone 2)** — Live read-only **Dashboard (`GET /dashboard`), Credit Balances (`GET /credits/balances`), and Warrants List (`GET /warrants`)** integration, plus live read-only **Cashier** authentication verification and `WebSessionHandoffService` contract verification.

---

## 2. Repository and Branch Baseline

Verified directly on `2026-12-14`:

| Check | Verified Result |
|---|---|
| **Repository Root** | `C:/Users/hp/Documents/ewarranty-project/ewa` |
| **Current Branch** | `feature/flutter-foundation` |
| **Current HEAD SHA** | `bffa736a70d171ea32ea90ce8f50d0d67dfb4e91` |
| **Recent Commits** | `bffa736` (Task 006A-R4A QR/Export Investigation) → `074ee06` (Task 006A Full API Audit) → `42bef03` (Task 006A-R3 Official Branding) → `1de085b` (Task 006A-R2 S09/S10) → `1917cec` (Task 006A-R1 S07/S08) → `5dbc291` (Task 006A Production Auth) |
| **Pre-Existing Local Working Tree (Preserved)** | `M .gitignore` (unstaged), `?? devtools_options.yaml` (untracked) |
| **Static Analysis (`flutter analyze`)** | `0` issues (`No issues found!`) |
| **Automated Test Suite (`flutter test`)** | **`97` passing tests** across `10` test files (`test/app/`, `test/core/`, `test/shared/`); mocked HTTP/storage only |
| **Integration Tests (`integration_test/`)** | `.gitkeep` only (`0` integration tests) |
| **Android `applicationId`** | Provisional `com.example.ewarrant_mobile` (`.debug` suffix for debug) — must be finalized before Play release & App Links |
| **Dependencies (`pubspec.yaml`)** | `material_ui`, `cupertino_icons`, `flutter_riverpod`, `dio`, `go_router`, `flutter_secure_storage`, `connectivity_plus` (no QR scanner, PDF viewer/generator, Custom Tabs, FCM, or share packages added yet) |

---

## 3. Evidence Sources Reviewed

All existing authoritative repository evidence was reconciled without duplicating prior discovery:

- **Discovery & Walkthrough Evidence:** `docs/discovery/business-module-inventory.md`, `screen-inventory.md`, `roles-and-permissions.md`, `evidence-register.md`, `network-analysis.md`; `reports/video-navigation-review/video-analysis.md`, `discovered-modules.md`, `timestamped-navigation-index.md`, `open-observations.md`.
- **Engineering & Planning Baseline:** `docs/engineering/official-module-inventory.md`, `functional-requirements.md`, `roles-permissions-matrix.md`, `mobile-screen-blueprint.md`, `api-requirements-matrix.md`, `backend-api-extension-register.md`, `development-backlog.md`, `flutter-architecture.md`, `implementation-readiness-report.md`, `flutter-foundation-report.md`, `flutter-foundation-independent-review.md`.
- **Task 006A & Forensic Reports:** `docs/task-reports/TASK_006A_REPORT.md`, `TASK_006A_R1_REPORT.md`, `TASK_006A_R2_REPORT.md`, `TASK_006A_R3_REPORT.md`, `TASK_006A_FULL_PRODUCTION_API_AUDIT_REPORT.md`, `TASK_006A-R4A_QR_VERIFICATION_AND_EXPORT_INVESTIGATION.md`.
- **API Contract & Codebase:** `../ewa-reference/ewarrant-openapi.yaml` (byte-for-byte identical to live `https://ewarrant.co.tz/api/v1/openapi`), `lib/**`, `test/**`, `pubspec.yaml`, `android/`.

### Authoritative Client Decisions Applied (`CLIENT CONFIRMED`)
1. Existing Business Owner and Cashier website accounts must work seamlessly in the Android app.
2. Production API base URL is `https://ewarrant.co.tz/api/v1`.
3. `POST /auth/web-session` is the officially approved approach for web modules without native APIs.
4. Missing CRUD APIs are client-agreed to be added on the backend; undocumented endpoints must never be invented.
5. Target distribution is **Google Play Store**.
6. Warranty PDFs are generated **on demand** (not permanently stored on the server); mobile PDF workflows must support generation, viewing, local download, and sharing.
7. Cashiers are governed by granular backend-enforced permissions managed by the Business Owner.
8. Production write testing is prohibited without explicit authorization and a safe staging environment.
9. Payment integration must strictly comply with Google Play Billing policies and the confirmed client billing decision.

---

## 4. Complete Owner Module and Action Inventory

All **26 Business Owner modules** (covering the 24 web/conditional modules plus Authentication/Account and Notifications/Push) are reconciled below. Modules that were locked or inaccessible in the unfunded demonstration account are explicitly marked as entitlement-gated / `UNKNOWN / NEEDS VERIFICATION` where unlocked UI was not visible.

| Code | Module | Category / Gate | Evidenced Action Count | Web-Session Module Key(s) |
|---|---|---|---|---|
| **M01** | Authentication & Session Management | Core / Public + Auth | 5 | None (native `/api/v1/auth/*`; web `/register`, `/forgot-password`) |
| **M02** | Executive Dashboard | Core / Store-Scoped | 5 | `dashboard` |
| **M03** | Warrants (Lifecycle, QR, PDF/PNG) | Core Operations | 12 | `warrants`, `view-warrant`, `create-warrant` |
| **M04** | Stock Dashboard & Inventory | **Entitlement-Gated** *(one-time credit purchase)* | 10 | `stock-dashboard`, `stock`, `stock-receipts`, `stock-take`, `stock-transfers`, `stock-transfer-history`, `stock-reports`, `purchases`, `pre-purchases` |
| **M05** | Sales & Quick Sale | Core / Stock-Backed | 4 | `sales`, `pending-sales` |
| **M06** | Invoices, Receipts & Proformas | Core Operations | 6 | `invoices`, `create-invoice` |
| **M07** | Returns, Expenses & Finance | Inventory / Finance | 4 | `returns`, `expenses`, `other-income`, `finance` |
| **M08** | Customers Directory & CRM | Core CRM | 6 | `customers` |
| **M09** | Google Contacts Import | CRM Integration | 3 | `google-contacts` |
| **M10** | Customer Reviews | Public Feedback | 3 | `reviews` |
| **M11** | Cashiers & Staff Management | Owner-Only Admin | 6 | `cashiers` |
| **M12** | Bulk SMS | Messaging | 4 | `sms` |
| **M13** | WhatsApp Channel | Messaging | 3 | `whatsapp` |
| **M14** | Support Chat | Support | 3 | `support` |
| **M15** | Notifications & Push Registration | Cross-Cutting | 3 | None (native `/notifications`, `/devices/push-token`) |
| **M16** | Public Business Profile | **Entitlement-Gated** *(1/6/12-mo subscription)* | 2 | `public-profile` |
| **M17** | Credits & Credit History | Billing *(Play Policy Gate)* | 3 | `credits` |
| **M18** | Credit Packages (Subscriptions) | Billing *(Play Policy Gate)* | 3 | `subscriptions` |
| **M19** | Warrant Reports & Analytics | Analytics | 4 | `reports` |
| **M20** | Activity Audit Logs | Audit | 2 | `activity` |
| **M21** | Stores & Multi-Branch Management | Owner-Only Admin | 5 | `stores` |
| **M22** | Business Settings (Profile & Prefs) | Settings | 5 | `profile` |
| **M23** | Warrant Terms | Settings | 2 | `warranty-terms` |
| **M24** | Warrant Periods | Settings | 3 | `warrant-periods` |
| **M25** | SMS Templates, Sender ID & SMS Logs | Messaging Settings | 5 | `sms-templates`, `sender-id`, `sms-logs` |
| **M26** | Warrant Products *(Conditional)* | **Conditional Sidebar** *(Settings toggle)* | 3 | None dedicated (uses `/product-suggestions` & `profile` toggle) |

*Note: Complete action-by-action breakdown appears in Section 11 (Master Feature Parity Matrix).*

---

## 5. Current Flutter Implementation Status

Verified directly against `lib/**` on `HEAD bffa736`:

### Implemented & Hardened
- **Core Networking & Security (`lib/core/network/`, `lib/core/security/`):** `ApiClient`, `EndpointPolicy`, `AuthTokenRefresher` (`S07`, `S09`, `S10`), `DioAuthRefreshExecutor`, `DioAuthLogoutExecutor`, `IdempotencyKeyGenerator`, `FlutterSecureStorageAdapter` (tokens + `device_id`), `AppLogger` (PII/token redaction), `ConnectivityMonitor`.
- **Authentication (`lib/features/authentication/`):** `ApiAuthRepository` (`POST /auth/login`, `GET /context`, `GET /me`, `POST /auth/logout`), `AuthController` (login, cold-start restore, refresh context, logout), `LoginScreen`, branded `SplashScreen` (Task 006A-R3).
- **Routing & Shells (`lib/core/routing/`, `lib/features/dashboard/`):** `GoRouter` fail-closed role guards, `OwnerDashboardShell` (5 tabs: Home shows `AuthenticatedContextSummary`; Warrants, Operations, Messaging, Manage show `_DeferredSectionPlaceholder`), `CashierDashboardShell` (3 tabs: Branch Home shows `AuthenticatedContextSummary`; Warrants, Customers show placeholder).
- **Models & Shared UI (`lib/shared/`):** `SuccessEnvelope`, `ErrorEnvelope`, `ResponseMeta`, `ApiError`, `PaginatedListData`, `PaginationMeta`, `HealthData`, plus `Ew*` widgets.

### Placeholder / Unimplemented Directories (`CONFIRMED`)
All **10** business feature folders contain **only `.gitkeep`** (`0` Dart files):
- `lib/features/cashiers/`, `credits/`, `customers/`, `inventory/`, `invoices/`, `notifications/`, `reports/`, `sales/`, `stores/`, `warrants/`.
- `integration_test/` contains **only `.gitkeep`**.

---

## 6. API Endpoint Coverage

Reconciled against live `https://ewarrant.co.tz/api/v1/openapi` (`v1.0.0`, OpenAPI `3.1.0`, `31` operations, `28` paths, `19` tags):

| API Coverage Group | Count | Endpoints | Current Flutter Status |
|---|---:|---|---|
| **Implemented in App (Unit-Tested)** | 5 | `POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout`, `GET /context`, `GET /me` | Implemented (`GET /context` Owner-restore live-verified in R3; Cashier live smoke pending) |
| **Model & Policy Only (No Caller)** | 1 | `GET /health` | `HealthData` + public `EndpointPolicy` exist; no repository/UI caller |
| **Fully Typed Read-Only (Ready Next)** | 2 | `GET /dashboard`, `GET /credits/balances` | Not implemented — **highest-readiness native endpoints** |
| **Untyped Read-Only Lists / Summaries** | 16 | `GET /warrants`, `/warrants/form-options`, `/customer-suggestions`, `/product-suggestions`, `/customers`, `/stock/products`, `/sales`, `/invoices`, `/purchases`, `/returns`, `/notifications`, `/subscriptions/status`, `/sms/campaigns`, `/reports/warrants`, `/support/conversations`, `/finance/entries` | Not implemented — require sample JSON responses (all 13 `ListData.items` and 3 `SuccessResponse` payloads are untyped) |
| **Idempotent Write Mutations (`Idempotency-Key` UUID)** | 4 | `POST /warrants`, `POST /stock/receipts`, `POST /sales`, `POST /invoices` | `EndpointPolicy` enforces UUID header; **intentionally deferred** until staging environment exists |
| **Context / Device / Handoff Mutations** | 3 | `PUT /context/store`, `POST /devices/push-token`, `POST /auth/web-session` | Not implemented (`PUT /context/store` intentionally deferred on production; `POST /auth/web-session` response shape untyped) |

---

## 7. Backend Extension Requirements

Aligned with `docs/engineering/backend-api-extension-register.md` (`EXT-01`–`EXT-12`) and `TASK_006A-R4A`:

| Priority | ID | Required Backend Extension | Why Required for Complete Owner Parity |
|---|---|---|---|
| **P0 (Schema)** | `SCH-01` | Sanitized sample JSON + OpenAPI typing for `Context`, `POST /auth/web-session`, `GET /warrants`, `/warrants/form-options`, and all 12 other `ListData.items` endpoints | Unblocks strongly typed DTOs, `view-warrant` UUID handoff, and safe parsing without guessing |
| **P1** | `EXT-04` | `GET /warrants/{uuid}`, `PUT`/`DELETE` warrant, and on-demand `GET /warrants/{uuid}/pdf` (`application/pdf` via existing `Dompdf 2.0.8`) | Core Owner warranty management & client-confirmed on-demand PDF view/download/share |
| **P1** | `EXT-10` | Public `GET /public/warrants/{code}` (8-char `hash_code` or `uuid`) + merchant `GET /reviews` & follow-up | Native in-app QR verification without browser redirect + App Links support |
| **P1** | `EXT-01` | Customer CRUD (`POST`, `PUT`, `GET /{id}` with warranty history) + import/export | High-frequency counter CRM parity |
| **P1** | `EXT-02` | Cashiers CRUD, store assignment, and 23-permission toggle API + official permission key enum | Owner staff management parity & strict backend-aligned Cashier RBAC |
| **P1** | `EXT-03` | Stores CRUD, store logo multipart upload, merge stores, and single-location `store_id` fix on `POST /stock/receipts` & `/invoices` | Multi-branch management & unblocking single-location writes |
| **P2** | `EXT-05` | Bulk SMS compose/send (idempotent), `GET /sms/logs` in `/api/v1`, SMS templates CRUD, Sender ID request | Messaging parity |
| **P2** | `EXT-06` | Credit history ledger & packages catalog *(checkout initiation gated on Play Billing policy)* | Billing visibility parity |
| **P2** | `EXT-07` | Business Settings CRUD, business logo multipart upload, Warrant Terms & Warrant Periods CRUD | Settings parity |
| **P3** | `EXT-08` | Invoice/Receipt/Proforma detail, payment update, void, and on-demand PDF download | Commercial document parity |
| **P3** | `EXT-09` | Unlocked Stock CRUD (edit stock, purchases, pre-purchase approval, pending sales, returns, transfers, stock-take, `Mkeka`, expenses/other-income) | Full inventory parity once unlocked workflows are confirmed |
| **P3** | `EXT-11` | Owner registration & Forgot Password OTP/reset *(if native preferred over web link)* | Onboarding parity |
| **P3** | `EXT-12` | Support thread messages/reply, WhatsApp status/replies, Activity audit logs, date/store-filtered Reports + CSV export, Google Contacts sync | Remaining Owner operational modules |

---

## 8. Web-Session Coverage and Limitations

`POST /api/v1/auth/web-session` (`bearerAuth`, **two-minute, single-use browser handoff**) declares **40** module identifiers (`ewarrant-openapi.yaml:678-688`):
- **Covered (40 modules):** `dashboard`, `warrants`, `view-warrant` *(requires `resource: uuid`)*, `create-warrant`, `customers`, `sales`, `stock-dashboard`, `stock`, `stock-receipts`, `stock-take`, `stock-transfers`, `stock-transfer-history`, `stock-reports`, `invoices`, `create-invoice`, `purchases`, `pre-purchases`, `pending-sales`, `returns`, `expenses`, `other-income`, `finance`, `reports`, `sms`, `sms-templates`, `sms-logs`, `google-contacts`, `credits`, `subscriptions`, `stores`, `cashiers`, `public-profile`, `profile`, `warranty-terms`, `warrant-periods`, `support`, `activity`, `reviews`, `sender-id`, `whatsapp`.
- **Not Covered by Web-Session:** Unauthenticated public QR verification (`/{hash_code}`), Owner Registration (`/register`), Forgot Password (`/forgot-password`), and conditional `Warrant Products` page (no dedicated enum key).
- **Mandatory Verification & Security Limitations (`UNKNOWN` / Risks):**
  1. **Untyped Response Schema:** `POST /auth/web-session` returns generic `SuccessResponse` — exact JSON key(s) for the handoff URL/token and expiry must be confirmed before coding `WebSessionHandoffService`.
  2. **Cashier Eligibility Unknown:** OpenAPI does not specify whether Cashiers may invoke `POST /auth/web-session` or how the web session enforces the 23 permissions.
  3. **Security Requirements:** Launch handoff URLs strictly via Android Chrome Custom Tabs (validated against `https://ewarrant.co.tz`), never log the single-use URL/token, and enforce single-use retry handling on expiry.
  4. **Play Billing Caution:** Opening `credits` or `subscriptions` via `web-session` inside a Google Play app is still subject to Google Play Payments Policy (external checkout links for digital goods/features require explicit Play policy compliance clearance).

---

## 9. QR, PDF and PNG Requirements

Reconciled from `TASK_006A-R4A` and client decisions:

- **PDF (Client-Confirmed On-Demand Generation):**
  - Production generates PDFs on demand server-side via PHP **`dompdf 2.0.8 + CPDF`** (`CONFIRMED`). Do **not** design permanent server-side PDF storage.
  - **Target Mobile Architecture:** Authenticated `GET /api/v1/warrants/{uuid}/pdf` (`EXT-04`, once backend adds it) streams `application/pdf` → Flutter saves to app-private cache/downloads directory → renders in native PDF viewer → shares via Android `Share` sheet (`FileProvider` / `share_plus`).
  - **Interim Fallback:** Until `EXT-04` ships, `POST /auth/web-session` (`module: "view-warrant"`, `resource: "<uuid>"`) provides authenticated browser access once `web-session` response shape and `GET /warrants` `uuid` field are confirmed.
- **PNG Export:**
  - Web PNG mechanism is `UNKNOWN` (absent from `../ewa-reference` and public `/verify`).
  - **Recommended Mobile Path:** Once typed warrant detail JSON (`EXT-04` or confirmed `GET /warrants`) is available, Flutter can render a branded certificate card widget and capture high-DPI PNG locally via `RepaintBoundary` for instant Android sharing without extra server load (subject to client confirmation).
- **QR Verification & Android App Links:**
  - Live `https://ewarrant.co.tz/{8-char-hex}` returns `301 Moved Permanently` → `/verify?id=<UUID>` (`text/html`, unauthenticated, inline base64 PNG barcode + QR).
  - **Phase 1 (Available Now):** Camera QR scanner (`mobile_scanner`) validates `https://ewarrant.co.tz/{8-char-hex}` and opens the public verification page in Chrome Custom Tabs.
  - **Phase 2 (Native In-App + App Links):** Requires (a) backend `EXT-10` public JSON verification endpoint, (b) finalized production `applicationId`, and (c) hosting `https://ewarrant.co.tz/.well-known/assetlinks.json` (currently `404`).

---

## 10. Cashier Permissions Assessment

Reconciled from `docs/engineering/roles-permissions-matrix.md` and `lib/features/authentication/presentation/auth_controller.dart`:

- **Visually Observed (`DIRECTLY OBSERVED` on Owner Web UI):** **23** per-cashier toggle switches: `Create Warrant`, `View Warrants`, `Export Warrants`, `Create Invoice`, `View Invoices`, `Export Invoices`, `Send Marketing Sms`, `Purchase Credits`, `View Financial Reports`, `View Products`, `View Stock`, `Manage Stock Products`, `View Purchases`, `Approve Pre Purchases`, `View Sales`, `Create Sales`, `Create Returns`, `Manage Expenses`, `View Activity Logs`, `View Sms Logs`, `Manage Sms Templates`, `Manage Warranty Terms`, `Manage Business Profile`; plus **2** business-wide visibility checkboxes (`Show buying price to cashiers and other users`, `Show profit to cashiers and other users`) and `Maximum Past Sale Days`.
- **Backend Enforcement Status (`UNKNOWN / NEEDS VERIFICATION`):** `ewarrant-openapi.yaml` declares `Context.permissions: string[]` with **zero** enumerated key strings. Live Cashier login has **not** yet been executed to capture actual `Context.user['role']` and `Context.permissions[]` strings.
- **Mandatory Mobile Rule:** UI navigation and action buttons must read `Context.permissions[]` purely as a presentation layer, while **always** relying on server-side `403 Forbidden` enforcement and never granting capabilities from UI state alone. Keep `AuthController._resolveRole()` fail-closed (`business_owner`, `owner`, `cashier` only).

---

## 11. Master Feature Parity Matrix

### Legend
- **Web Evidence:** `DIRECTLY OBSERVED` | `API DOCUMENTED` | `CLIENT CONFIRMED` | `INFERRED` | `UNKNOWN / NEEDS VERIFICATION`
- **Flutter Status:** `IMPLEMENTED AND TESTED` | `IMPLEMENTED BUT NOT VERIFIED` | `PARTIALLY IMPLEMENTED` | `PLACEHOLDER / MOCK ONLY` | `NOT IMPLEMENTED` | `BLOCKED BY BACKEND` | `UNKNOWN`

| ID | Module | Owner Action | Web Evidence | API Support | Web-session Option | Flutter Status | Backend Dependency | Tests | Implementation Task |
|---|---|---|---|---|---|---|---|---|---|
| A001 | M01 Auth | Sign in with phone & password (`X-App-Variant`) | DIRECTLY OBSERVED + API DOCUMENTED + CLIENT CONFIRMED | `POST /auth/login` | No | IMPLEMENTED BUT NOT VERIFIED | Live Cashier smoke check | Unit/widget (97 suite); live Owner+Cashier smoke | M1 / Task 006C |
| A002 | M01 Auth | Cold-start session restore & rotating token refresh | API DOCUMENTED + CLIENT CONFIRMED | `POST /auth/refresh`, `GET /context` | No | IMPLEMENTED AND TESTED | Refresh TTL confirmation | Unit/security (`S07`–`S10`); live Owner restore verified | Done (verify Cashier) |
| A003 | M01 Auth | Logout & revoke current device session | DIRECTLY OBSERVED + API DOCUMENTED | `POST /auth/logout` | No | IMPLEMENTED BUT NOT VERIFIED | None | Unit (`005d`, `006a`); live smoke check | M2 / Task 006C |
| A004 | M01 Auth | View authenticated user/business/permissions context | API DOCUMENTED | `GET /me`, `GET /context` | No | IMPLEMENTED AND TESTED | `SCH-01` (`user`/`business`/`permissions` typing) | Unit + Owner restore verified | M2 / Task 006C |
| A005 | M01 Auth | Business Owner registration & Forgot Password | DIRECTLY OBSERVED | None in `/api/v1` | No (public web `/register`, `/forgot-password`) | NOT IMPLEMENTED | `EXT-11` (or external browser link) | Widget link test | M2 |
| A006 | M02 Dashboard | View store-scoped KPIs & credit balances | DIRECTLY OBSERVED + API DOCUMENTED | `GET /dashboard` (`Dashboard` typed) | `dashboard` | NOT IMPLEMENTED | None (fully typed!) | Repo + widget + golden tests | M2 / Task 006C |
| A007 | M02 Dashboard | Filter dashboard by date presets & custom range | DIRECTLY OBSERVED | Missing date params on `GET /dashboard` | `dashboard` | BLOCKED BY BACKEND | `EXT-12` (add `from`/`to`/`preset` params) | Filter query tests | M2 |
| A008 | M02 Dashboard | Switch active store scope from dashboard | DIRECTLY OBSERVED + API DOCUMENTED | `PUT /context/store` + `store_id` query | `dashboard` | NOT IMPLEMENTED | Staging env for write test | Repo + provider + UI tests | M2 |
| A009 | M02 Dashboard | View Financial Summary & Quick Actions (`New Warrant`, `New Sale`, `Buy Credits`) | DIRECTLY OBSERVED | Partial (`GET /dashboard`) | `dashboard` | PLACEHOLDER / MOCK ONLY | Confirm financial summary fields | Widget navigation tests | M2 |
| A010 | M02 Dashboard | Display non-blocking Out-of-Credits banner | DIRECTLY OBSERVED | `GET /dashboard` / `GET /credits/balances` | `credits` | NOT IMPLEMENTED | None | Widget banner state tests | M2 |
| A011 | M03 Warrants | List, search, filter & paginate warrants | DIRECTLY OBSERVED + API DOCUMENTED | `GET /warrants` (`ListData` untyped) | `warrants` | PLACEHOLDER / MOCK ONLY | `SCH-01` (item schema) | Repo + pagination + widget tests | M2 / Task 006C |
| A012 | M03 Warrants | Fetch authoritative warrant form options | API DOCUMENTED | `GET /warrants/form-options` (untyped) | `create-warrant` | NOT IMPLEMENTED | `SCH-01` (response shape) | Repo parsing tests | M4 |
| A013 | M03 Warrants | Create warrant (multi-item, sale/invoice/notification options, `Idempotency-Key`) | DIRECTLY OBSERVED + API DOCUMENTED | `POST /warrants` (typed req, untyped resp) | `create-warrant` | NOT IMPLEMENTED | `SCH-01` + staging env | Idempotency + form validation + repo tests | M4 |
| A014 | M03 Warrants | Scan IMEI/serial barcode during warrant creation | DIRECTLY OBSERVED | Local camera → `serial_number` | `create-warrant` | NOT IMPLEMENTED | None | Scanner parsing + manual fallback tests | M4 |
| A015 | M03 Warrants | View single warranty certificate details | DIRECTLY OBSERVED | None (`GET /warrants/{id}` absent) | `view-warrant` (`resource: uuid`) | BLOCKED BY BACKEND | `EXT-04` (or confirmed `GET /warrants` fields) | Detail screen widget tests | M4 |
| A016 | M03 Warrants | Edit existing warranty certificate | DIRECTLY OBSERVED | None in `/api/v1` | `warrants` / `view-warrant` | BLOCKED BY BACKEND | `EXT-04` (interim `web-session`) | Edit form + repo tests | M4 |
| A017 | M03 Warrants | Void / delete warranty certificate | DIRECTLY OBSERVED | None in `/api/v1` | `warrants` | BLOCKED BY BACKEND | `EXT-04` (interim `web-session`) | Confirm dialog + repo tests | M4 |
| A018 | M03 Warrants | Scan QR & verify public warranty (`https://ewarrant.co.tz/{hash}`) | DIRECTLY OBSERVED + CLIENT CONFIRMED | None in `/api/v1` (HTML `/verify?id=<UUID>`) | No (public Custom Tab fallback) | BLOCKED BY BACKEND | `EXT-10` + `assetlinks.json` + final `applicationId` | URL validation + scanner + deep-link tests | M4 |
| A019 | M03 Warrants | Generate, view & download warranty PDF on demand | DIRECTLY OBSERVED + CLIENT CONFIRMED | None in `/api/v1` (`dompdf` web-only) | `view-warrant` | BLOCKED BY BACKEND | `EXT-04` (`GET /warrants/{uuid}/pdf`) | Binary download + PDF viewer tests | M4 |
| A020 | M03 Warrants | Share warranty PDF natively via Android Share sheet | CLIENT CONFIRMED | Depends on A019 | No (native share) | BLOCKED BY BACKEND | `EXT-04` | FileProvider + share intent tests | M4 |
| A021 | M03 Warrants | Export / share warranty certificate as PNG | DIRECTLY OBSERVED | None in `/api/v1` | `view-warrant` | BLOCKED BY BACKEND | `EXT-04` (or local `RepaintBoundary` once detail JSON exists) | PNG capture + share tests | M4 |
| A022 | M03 Warrants | Import warrants in bulk | DIRECTLY OBSERVED | None in `/api/v1` | `warrants` | BLOCKED BY BACKEND | `EXT-04` (interim `web-session`) | Web-session handoff test | M4 |
| A023 | M04 Stock | View Stock Dashboard entitlement gate & unlock status | DIRECTLY OBSERVED + API DOCUMENTED | `GET /dashboard` (`stock_dashboard_access`, `stock_access_model`) | `stock-dashboard` | PLACEHOLDER / MOCK ONLY | Clarify `stock_access_model` values | Gate UI state tests | M7 |
| A024 | M04 Stock | List, search & filter approved stock products | API DOCUMENTED | `GET /stock/products` (`ListData` untyped) | `stock` | NOT IMPLEMENTED | `SCH-01` + cashier redaction rules | Repo + pagination tests | M7 |
| A025 | M04 Stock | Add stock products or quantities (`POST /stock/receipts`) | API DOCUMENTED | `POST /stock/receipts` (`Idempotency-Key`) | `stock-receipts` | NOT IMPLEMENTED | `SCH-01` + `EXT-03` (`store_id >= 1` fix) + staging | Idempotency + validation tests | M7 |
| A026 | M04 Stock | Edit / manage existing stock products | INFERRED (`Manage Stock Products` toggle) | None in `/api/v1` | `stock` | BLOCKED BY BACKEND | `EXT-09` (interim `web-session`) | Web-session / CRUD tests | M7 |
| A027 | M04 Stock | List purchases | API DOCUMENTED | `GET /purchases` (`ListData` untyped) | `purchases` | NOT IMPLEMENTED | `SCH-01` | Repo + list widget tests | M7 |
| A028 | M04 Stock | Create / manage purchases | UNKNOWN / NEEDS VERIFICATION | None in `/api/v1` | `purchases` | BLOCKED BY BACKEND | `EXT-09` (interim `web-session`) | Web-session handoff test | M7 |
| A029 | M04 Stock | View & approve pre-purchases | INFERRED (`Approve Pre Purchases` toggle) | None in `/api/v1` | `pre-purchases` | BLOCKED BY BACKEND | `EXT-09` (interim `web-session`) | Web-session handoff test | M7 |
| A030 | M04 Stock | Perform stock take | API DOCUMENTED (`web-session` enum) | None in `/api/v1` | `stock-take` | BLOCKED BY BACKEND | `EXT-09` (interim `web-session`) | Web-session handoff test | M7 |
| A031 | M04 Stock | Create stock transfers & view transfer history | API DOCUMENTED (`web-session` enum) | None in `/api/v1` | `stock-transfers`, `stock-transfer-history` | BLOCKED BY BACKEND | `EXT-09` (interim `web-session`) | Web-session handoff test | M7 |
| A032 | M04 Stock | View stock reports & `Mkeka` sheets | DIRECTLY OBSERVED (banner copy) | None in `/api/v1` | `stock-reports`, `stock-dashboard` | BLOCKED BY BACKEND | `EXT-09` (interim `web-session`) | Web-session handoff test | M7 |
| A033 | M05 Sales | List, search & filter sales | API DOCUMENTED | `GET /sales` (`ListData` untyped) | `sales` | NOT IMPLEMENTED | `SCH-01` | Repo + list widget tests | M5 |
| A034 | M05 Sales | Create stock-backed sale / Quick Sale (optional auto-warrant) | DIRECTLY OBSERVED + API DOCUMENTED | `POST /sales` (`Idempotency-Key`) | `sales` | NOT IMPLEMENTED | `SCH-01` + `payment_mode` enum + staging | Idempotency + `SaleItemInput` `anyOf` tests | M5 |
| A035 | M05 Sales | View & complete pending sales | DIRECTLY OBSERVED (banner) + API DOCUMENTED (`web-session`) | None in `/api/v1` | `pending-sales` | BLOCKED BY BACKEND | `EXT-09` (interim `web-session`) | Web-session handoff test | M5 |
| A036 | M05 Sales | Respect `Maximum Past Sale Days` rule | DIRECTLY OBSERVED | Server-enforced (setting undocumented in `/api/v1`) | `sales` | NOT IMPLEMENTED | `EXT-07` (expose setting value) | Validation error mapping tests | M5 |
| A037 | M06 Invoices | List, search & filter invoices, receipts & proformas | DIRECTLY OBSERVED + API DOCUMENTED | `GET /invoices` (`ListData` untyped) | `invoices` | NOT IMPLEMENTED | `SCH-01` | Repo + filter + list tests | M6 |
| A038 | M06 Invoices | Create invoice, receipt or proforma (`Idempotency-Key`) | DIRECTLY OBSERVED + API DOCUMENTED | `POST /invoices` (typed req, untyped resp) | `create-invoice` | NOT IMPLEMENTED | `SCH-01` + `EXT-03` (`store_id >= 1` fix) + staging | Idempotency + form tests | M6 |
| A039 | M06 Invoices | View single invoice/receipt/proforma detail | INFERRED | None in `/api/v1` | `invoices` | BLOCKED BY BACKEND | `EXT-08` (interim `web-session`) | Detail widget tests | M6 |
| A040 | M06 Invoices | Record payment / update payment status (`Paid`/`Partial`/`Pending`) | DIRECTLY OBSERVED (KPIs) | None in `/api/v1` | `invoices` | BLOCKED BY BACKEND | `EXT-08` (interim `web-session`) | Payment update tests | M6 |
| A041 | M06 Invoices | Void or edit document | INFERRED | None in `/api/v1` | `invoices` | BLOCKED BY BACKEND | `EXT-08` (interim `web-session`) | Mutation + error tests | M6 |
| A042 | M06 Invoices | Download & share invoice/receipt/proforma PDF | DIRECTLY OBSERVED (`index.html`) | None in `/api/v1` | `invoices` | BLOCKED BY BACKEND | `EXT-08` | PDF download + share tests | M6 |
| A043 | M07 Returns/Finance | List & search product returns | API DOCUMENTED | `GET /returns` (`ListData` untyped) | `returns` | NOT IMPLEMENTED | `SCH-01` | Repo + list widget tests | M7 |
| A044 | M07 Returns/Finance | Create / process product return | INFERRED (`Create Returns` toggle) | None in `/api/v1` | `returns` | BLOCKED BY BACKEND | `EXT-09` (interim `web-session`) | Web-session handoff test | M7 |
| A045 | M07 Returns/Finance | List recent expense & other-income entries | API DOCUMENTED | `GET /finance/entries` (`ListData` untyped; no `page` param) | `finance` | NOT IMPLEMENTED | `SCH-01` + pagination params | Repo + list widget tests | M7 / M12 |
| A046 | M07 Returns/Finance | Create / manage expenses & other-income entries | INFERRED (`Manage Expenses` toggle) | None in `/api/v1` | `expenses`, `other-income`, `finance` | BLOCKED BY BACKEND | `EXT-09` (interim `web-session`) | Web-session handoff test | M7 |
| A047 | M08 Customers | List, search & paginate customers | DIRECTLY OBSERVED + API DOCUMENTED | `GET /customers` (`ListData` untyped) | `customers` | NOT IMPLEMENTED | `SCH-01` | Repo + pagination tests | M3 |
| A048 | M08 Customers | Autosuggest customers during warrant/invoice entry | API DOCUMENTED | `GET /customer-suggestions` (`search` min 2) | None | NOT IMPLEMENTED | `SCH-01` | Debounced search + repo tests | M3 |
| A049 | M08 Customers | View customer detail & linked warranty history | DIRECTLY OBSERVED | None in `/api/v1` | `customers` | BLOCKED BY BACKEND | `EXT-01` (interim `web-session`) | Detail widget tests | M3 |
| A050 | M08 Customers | Create customer manually (`+ Add customer`) | DIRECTLY OBSERVED | None in `/api/v1` (auto-created via `POST /warrants` only) | `customers` | BLOCKED BY BACKEND | `EXT-01` (interim `web-session`) | Form validation + repo tests | M3 |
| A051 | M08 Customers | Edit customer profile (`pencil`) | DIRECTLY OBSERVED | None in `/api/v1` | `customers` | BLOCKED BY BACKEND | `EXT-01` (interim `web-session`) | Form + repo tests | M3 |
| A052 | M08 Customers | Import / export customers (`Export selected`, `Export all`) | DIRECTLY OBSERVED | None in `/api/v1` | `customers` | BLOCKED BY BACKEND | `EXT-01` (interim `web-session`) | Web-session / share tests | M3 |
| A053 | M09 Google Contacts | View Google Contacts connection status & imported count | DIRECTLY OBSERVED | None in `/api/v1` | `google-contacts` | BLOCKED BY BACKEND | `EXT-12` (interim `web-session`) | Web-session handoff test | M3 |
| A054 | M09 Google Contacts | Connect / disconnect Google OAuth account | DIRECTLY OBSERVED | None in `/api/v1` | `google-contacts` | BLOCKED BY BACKEND | `EXT-12` (interim `web-session`) | Custom Tabs OAuth handoff test | M3 |
| A055 | M09 Google Contacts | Preview duplicates & import Google Contacts | DIRECTLY OBSERVED | None in `/api/v1` | `google-contacts` | BLOCKED BY BACKEND | `EXT-12` (interim `web-session`) | Web-session handoff test | M3 |
| A056 | M10 Reviews | View review KPIs (`Average Rating`, `Reviews`, `Needs Follow-up`, `Contact Allowed`) | DIRECTLY OBSERVED | None in `/api/v1` | `reviews` | BLOCKED BY BACKEND | `EXT-10` (interim `web-session`) | Widget KPI tests | M12 |
| A057 | M10 Reviews | List customer reviews feed | DIRECTLY OBSERVED | None in `/api/v1` | `reviews` | BLOCKED BY BACKEND | `EXT-10` (interim `web-session`) | List widget tests | M12 |
| A058 | M10 Reviews | Resolve follow-up / contact customer | INFERRED | None in `/api/v1` | `reviews` | BLOCKED BY BACKEND | `EXT-10` (interim `web-session`) | Action + launcher tests | M12 |
| A059 | M11 Cashiers | List & search cashier accounts | DIRECTLY OBSERVED | None in `/api/v1` | `cashiers` | BLOCKED BY BACKEND | `EXT-02` (interim `web-session`) | List widget tests | M9 |
| A060 | M11 Cashiers | Create cashier account (`+ Add Cashier`) | DIRECTLY OBSERVED | None in `/api/v1` | `cashiers` | BLOCKED BY BACKEND | `EXT-02` (interim `web-session`) | Form + validation tests | M9 |
| A061 | M11 Cashiers | Edit cashier & assign store(s) | DIRECTLY OBSERVED | None in `/api/v1` | `cashiers` | BLOCKED BY BACKEND | `EXT-02` (interim `web-session`) | Store assignment tests | M9 |
| A062 | M11 Cashiers | Toggle 23 granular cashier permissions | DIRECTLY OBSERVED + CLIENT CONFIRMED | None in `/api/v1` | `cashiers` | BLOCKED BY BACKEND | `EXT-02` (official 23-key enum) | Grouped toggle + persistence tests | M9 |
| A063 | M11 Cashiers | Activate / deactivate cashier account | DIRECTLY OBSERVED | None in `/api/v1` | `cashiers` | BLOCKED BY BACKEND | `EXT-02` (interim `web-session`) | Toggle + confirm tests | M9 |
| A064 | M11 Cashiers | Impersonate / switch to cashier view | DIRECTLY OBSERVED (icon only; behavior unverified) | None in `/api/v1` | `cashiers` | UNKNOWN | Confirm if supported/desired on mobile | Pending decision | M9 |
| A065 | M12 Bulk SMS | Compose & send Bulk SMS campaign (3-step, recipient filters, credit check) | DIRECTLY OBSERVED | None in `/api/v1` | `sms` | BLOCKED BY BACKEND | `EXT-05` (idempotent send) | Stepper + validation tests | M10 |
| A066 | M12 Bulk SMS | List mobile-visible SMS campaigns | DIRECTLY OBSERVED + API DOCUMENTED | `GET /sms/campaigns` (`ListData` untyped; no `page` param) | `sms` | PLACEHOLDER / MOCK ONLY | `SCH-01` + pagination params | Repo + list widget tests | M10 |
| A067 | M12 Bulk SMS | View Bulk SMS message logs tab | DIRECTLY OBSERVED | None in `/api/v1` | `sms` / `sms-logs` | BLOCKED BY BACKEND | `EXT-05` (interim `web-session`) | List widget tests | M10 |
| A068 | M12 Bulk SMS | Navigate to Buy SMS Credits | DIRECTLY OBSERVED | Links to Credits / Packages | `credits` | NOT IMPLEMENTED | Play Billing policy gate | Navigation test | M10 / M11 |
| A069 | M13 WhatsApp | View WhatsApp credit balance, channel status & template info | DIRECTLY OBSERVED + API DOCUMENTED (balance only) | `GET /credits/balances` (`whatsapp` only) | `whatsapp` | NOT IMPLEMENTED | `EXT-12` (status/template metadata) | Status card widget tests | M10 |
| A070 | M13 WhatsApp | View, search & filter Customer WhatsApp Replies | DIRECTLY OBSERVED | None in `/api/v1` | `whatsapp` | BLOCKED BY BACKEND | `EXT-12` (interim `web-session`) | Inbox list tests | M10 |
| A071 | M13 WhatsApp | Open linked warrant from a WhatsApp reply | INFERRED | Depends on A015 + A070 | `whatsapp` / `view-warrant` | BLOCKED BY BACKEND | `EXT-04` + `EXT-12` | Deep-navigation test | M10 |
| A072 | M14 Support | List recent support conversations | DIRECTLY OBSERVED + API DOCUMENTED | `GET /support/conversations` (`ListData` untyped; no `page` param) | `support` | NOT IMPLEMENTED | `SCH-01` + pagination params | Repo + list widget tests | M10 |
| A073 | M14 Support | View support thread messages | DIRECTLY OBSERVED | None in `/api/v1` | `support` | BLOCKED BY BACKEND | `EXT-12` (interim `web-session`) | Chat thread UI tests | M10 |
| A074 | M14 Support | Send support reply message | DIRECTLY OBSERVED (composer UI) | None in `/api/v1` | `support` | BLOCKED BY BACKEND | `EXT-12` (interim `web-session`) | Send + error handling tests | M10 |
| A075 | M15 Notifications | List in-app notifications (`page`, `per_page`) | API DOCUMENTED | `GET /notifications` (`ListData` untyped) | None | NOT IMPLEMENTED | `SCH-01` | Repo + pagination tests | M10 |
| A076 | M15 Notifications | Register / disable device push token (FCM) | API DOCUMENTED | `POST /devices/push-token` (typed req, untyped resp) | None | NOT IMPLEMENTED | Firebase/FCM project config | Repo + lifecycle toggle tests | M10 |
| A077 | M15 Notifications | Display unread badges (support, sender_id, actions, stock) | DIRECTLY OBSERVED (HAR 1–3) | Partial (`GET /notifications`) | None | NOT IMPLEMENTED | Confirm unread count fields in `GET /notifications` | Badge state tests | M10 |
| A078 | M16 Public Profile | View subscription entitlement gate | DIRECTLY OBSERVED | `GET /subscriptions/status` (untyped) | `public-profile` | NOT IMPLEMENTED | `SCH-01` | Gate UI test | M12 |
| A079 | M16 Public Profile | Configure & publish Public Business Profile | UNKNOWN / NEEDS VERIFICATION (locked in video) | None in `/api/v1` | `public-profile` | BLOCKED BY BACKEND | `EXT-07` + unlocked UI spec (interim `web-session`) | Web-session handoff test | M12 |
| A080 | M17 Credits | View authoritative credit balances (Warrant, SMS, WhatsApp) | DIRECTLY OBSERVED + API DOCUMENTED | `GET /credits/balances` (`CreditBalances` typed) | `credits` | NOT IMPLEMENTED | None (fully typed!) | Repo + widget tests | M2 / Task 006C |
| A081 | M17 Credits | View Credit History ledger | DIRECTLY OBSERVED | None in `/api/v1` | `credits` | BLOCKED BY BACKEND | `EXT-06` (interim `web-session`) | Ledger list tests | M11 |
| A082 | M17 Credits | Purchase a-la-carte Warrant/WhatsApp credits (Play-policy compliant) | DIRECTLY OBSERVED + CLIENT CONFIRMED | None in `/api/v1` | `credits` *(subject to Play Policy!)* | BLOCKED BY BACKEND | `EXT-06` + Google Play Billing compliance decision | Billing flow tests | M11 |
| A083 | M18 Subscriptions | View current business subscription & entitlements | DIRECTLY OBSERVED + API DOCUMENTED | `GET /subscriptions/status` (untyped) | `subscriptions` | NOT IMPLEMENTED | `SCH-01` | Repo + status widget tests | M11 |
| A084 | M18 Subscriptions | Browse 1/6/12-month Credit Packages & pricing | DIRECTLY OBSERVED | None in `/api/v1` | `subscriptions` | BLOCKED BY BACKEND | `EXT-06` (interim `web-session`) | Tier cards widget tests | M11 |
| A085 | M18 Subscriptions | Purchase / renew subscription package (Play-policy compliant) | DIRECTLY OBSERVED + CLIENT CONFIRMED | None in `/api/v1` | `subscriptions` *(subject to Play Policy!)* | BLOCKED BY BACKEND | `EXT-06` + Google Play Billing compliance decision | Billing flow tests | M11 |
| A086 | M19 Reports | View warrant counts by status | DIRECTLY OBSERVED + API DOCUMENTED | `GET /reports/warrants` (untyped; no date/`store_id` params) | `reports` | NOT IMPLEMENTED | `SCH-01` + `EXT-12` (filters + `R-04` expiry bug check) | Repo + KPI widget tests | M12 |
| A087 | M19 Reports | Filter Warrant Detail Report by date range & store | DIRECTLY OBSERVED | None in `/api/v1` | `reports` | BLOCKED BY BACKEND | `EXT-12` (interim `web-session`) | Filter + table/card tests | M12 |
| A088 | M19 Reports | View 7 analytical charts (Top Products, Gender, Customer Type, Store, Region, Credit Flow, Monthly Trend) | DIRECTLY OBSERVED | None in `/api/v1` | `reports` | BLOCKED BY BACKEND | `EXT-12` (interim `web-session`) | Chart widget tests | M12 |
| A089 | M19 Reports | Export Warrant Report as CSV & share | DIRECTLY OBSERVED | None in `/api/v1` | `reports` | BLOCKED BY BACKEND | `EXT-12` (interim `web-session`) | CSV export + share tests | M12 |
| A090 | M20 Activity | List chronological business activity audit events | DIRECTLY OBSERVED | None in `/api/v1` | `activity` | BLOCKED BY BACKEND | `EXT-12` (interim `web-session`) | Timeline list tests | M12 |
| A091 | M20 Activity | Filter / search activity audit events | INFERRED | None in `/api/v1` | `activity` | BLOCKED BY BACKEND | `EXT-12` (interim `web-session`) | Filter tests | M12 |
| A092 | M21 Stores | List allowed stores & active store indicator | DIRECTLY OBSERVED + API DOCUMENTED | `GET /context` (`stores[]`, `active_store_id`) | `stores` | PARTIALLY IMPLEMENTED | `SCH-01` (extra store fields: phone, address, logo) | Already tested in `UserContext`; needs dedicated Stores screen | M8 |
| A093 | M21 Stores | Create store (with optional Store Logo & branding toggle) | DIRECTLY OBSERVED | None in `/api/v1` | `stores` | BLOCKED BY BACKEND | `EXT-03` (interim `web-session`) | Form + multipart upload tests | M8 |
| A094 | M21 Stores | Edit store details & upload/update Store Logo | DIRECTLY OBSERVED | None in `/api/v1` | `stores` | BLOCKED BY BACKEND | `EXT-03` (interim `web-session`) | Form + logo upload tests | M8 |
| A095 | M21 Stores | Switch active store context for device | DIRECTLY OBSERVED + API DOCUMENTED | `PUT /context/store` (`store_id`: int / `"all"` / null) | `stores` | NOT IMPLEMENTED | Staging env for write test | Repo + context refresh tests | M2 / M8 |
| A096 | M21 Stores | Merge stores (source → destination with `MERGE` confirmation) | DIRECTLY OBSERVED | None in `/api/v1` | `stores` | BLOCKED BY BACKEND | `EXT-03` (interim `web-session`) | Typed confirmation dialog tests | M8 |
| A097 | M22 Settings | View business profile & settings | DIRECTLY OBSERVED + API DOCUMENTED (partial) | `GET /context` (`business` untyped) | `profile` | PARTIALLY IMPLEMENTED | `EXT-07` + `SCH-01` | Settings screen widget tests | M8 |
| A098 | M22 Settings | Edit business profile (name, phone, SMS number, email, address) | DIRECTLY OBSERVED | None in `/api/v1` | `profile` | BLOCKED BY BACKEND | `EXT-07` (interim `web-session`) | Form + validation tests | M8 |
| A099 | M22 Settings | Upload / update Business Logo | DIRECTLY OBSERVED | None in `/api/v1` | `profile` | BLOCKED BY BACKEND | `EXT-07` (multipart upload + `logo_url` in `Context`) | Image picker + upload tests | M8 |
| A100 | M22 Settings | Configure notification channel/recipient defaults & `Maximum Past Sale Days` | DIRECTLY OBSERVED | None in `/api/v1` | `profile` | BLOCKED BY BACKEND | `EXT-07` (interim `web-session`) | Preference toggle tests | M8 |
| A101 | M22 Settings | Toggle cashier financial visibility (`buying price`, `profit`), public reviews & `Warrant Products` sidebar | DIRECTLY OBSERVED | None in `/api/v1` | `profile` | BLOCKED BY BACKEND | `EXT-07` (interim `web-session`) | Toggle + state tests | M8 |
| A102 | M23 Terms | View default warranty terms | DIRECTLY OBSERVED | Partial (`GET /warrants/form-options` untyped) | `warranty-terms` | NOT IMPLEMENTED | `SCH-01` / `EXT-07` | Viewer widget tests | M8 |
| A103 | M23 Terms | Edit rich-text default warranty terms | DIRECTLY OBSERVED | None in `/api/v1` | `warranty-terms` | BLOCKED BY BACKEND | `EXT-07` (interim `web-session`) | Editor + save tests | M8 |
| A104 | M24 Periods | List configured warranty periods | DIRECTLY OBSERVED | Partial (`GET /warrants/form-options` untyped) | `warrant-periods` | NOT IMPLEMENTED | `SCH-01` / `EXT-07` | List widget tests | M8 |
| A105 | M24 Periods | Add preset or custom warranty period | DIRECTLY OBSERVED | None in `/api/v1` | `warrant-periods` | BLOCKED BY BACKEND | `EXT-07` (interim `web-session`) | Form + repo tests | M8 |
| A106 | M24 Periods | Delete / edit warranty period | DIRECTLY OBSERVED | None in `/api/v1` | `warrant-periods` | BLOCKED BY BACKEND | `EXT-07` (interim `web-session`) | Delete confirm + repo tests | M8 |
| A107 | M25 SMS Config | List, edit & reset 4 automated SMS templates (`{{variables}}`) | DIRECTLY OBSERVED | None in `/api/v1` | `sms-templates` | BLOCKED BY BACKEND | `EXT-05` (interim `web-session`) | Template editor + variable tests | M10 |
| A108 | M25 SMS Config | View Sender ID entitlement gate & request history | DIRECTLY OBSERVED | None in `/api/v1` | `sender-id` | BLOCKED BY BACKEND | `EXT-05` (interim `web-session`) | Gate + list tests | M10 |
| A109 | M25 SMS Config | Submit custom 11-char Sender ID request | DIRECTLY OBSERVED | None in `/api/v1` | `sender-id` | BLOCKED BY BACKEND | `EXT-05` (interim `web-session`) | 11-char validation tests | M10 |
| A110 | M25 SMS Config | List & search outbound SMS logs | DIRECTLY OBSERVED (HAR 3 legacy `/api/sms/logs`) | None in `/api/v1` | `sms-logs` | BLOCKED BY BACKEND | `EXT-05` (expose in `/api/v1`) | Search + list tests | M10 |
| A111 | M25 SMS Config | Retry failed SMS / inspect error details | DIRECTLY OBSERVED (`RETRY` / `ERROR` cols) | None in `/api/v1` | `sms-logs` | BLOCKED BY BACKEND | `EXT-05` (interim `web-session`) | Retry + error dialog tests | M10 |
| A112 | M26 Products | Toggle `Warrant Products` sidebar visibility | DIRECTLY OBSERVED | None in `/api/v1` | `profile` | BLOCKED BY BACKEND | `EXT-07` | Settings toggle test | M3 / M8 |
| A113 | M26 Products | Product catalog / approved stock autosuggest | DIRECTLY OBSERVED + API DOCUMENTED | `GET /product-suggestions` (`search` min 2, `stock_only`) | None | NOT IMPLEMENTED | `SCH-01` | Debounced search + repo tests | M3 |
| A114 | M26 Products | Manage Warrant Products catalog (list/create/edit/delete) | UNKNOWN / NEEDS VERIFICATION (page hidden) | None in `/api/v1` | None documented | BLOCKED BY BACKEND | Confirm page UI + `EXT-09` | Pending backend spec | M3 |

### Exact Action Summary Totals (Cross-Checked Programmatically Against Matrix Above)

| Metric | Count |
|---|---:|
| **Total Owner Modules Identified** | **26** |
| **Total Individual Owner Actions Identified** | **114** |
| `IMPLEMENTED AND TESTED` | **2** (`A002`, `A004`) |
| `IMPLEMENTED BUT NOT VERIFIED` *(unit-tested; live smoke pending)* | **2** (`A001`, `A003`) |
| `PARTIALLY IMPLEMENTED` | **2** (`A092`, `A097`) |
| `PLACEHOLDER / MOCK ONLY` *(shell tab placeholder only)* | **4** (`A009`, `A011`, `A023`, `A066`) |
| `NOT IMPLEMENTED` *(API documented or client-side feasible without new endpoints)* | **33** |
| `BLOCKED BY BACKEND` *(missing native `/api/v1` endpoint; most have `web-session` interim option)* | **70** |
| `UNKNOWN` *(requires product/backend clarification before scoping)* | **1** (`A064`) |

---

## 12. Major Milestone Roadmap

Each milestone below specifies scope, dependencies, affected files, backend/web-session needs, security controls, testing, and Definition of Done.

### Milestone 1 — Baseline Reconciliation & Execution Backlog *(This Task — Complete)*
- **Scope:** Authoritative repo/API/feature reconciliation, master parity matrix, and 13-milestone execution plan.
- **Deliverable:** `docs/task-reports/TASK_006B_OWNER_PARITY_EXECUTION_BASELINE.md`.
- **DoD:** Verified against live repo HEAD, `flutter analyze`/`test` green, zero app code modified, committed and pushed.

### Milestone 2 — App Navigation, Dashboard, Account, Store Context & Web-Session Foundation (`TASK 006C` — **IMMEDIATE NEXT**)
- **Scope:** Live read-only `GET /dashboard` (`A006`, `A009`, `A010`), `GET /credits/balances` (`A080`), read-only `GET /warrants` preview (`A011`), `GET /health` diagnostic, live Cashier read-only auth smoke verification (`A001`–`A004`), Owner navigation shell (`Home`, `Warrants`, `Operations`, `Messaging`, `Manage` drawers/hubs), `PUT /context/store` switcher (wired behind staging/write guard, `A008`/`A095`), and `WebSessionHandoffService` (`POST /auth/web-session` via Android Chrome Custom Tabs once `SCH-01` confirms response shape).
- **Dependencies:** M1; `SCH-01` for `POST /auth/web-session` & `GET /warrants` items; staging env for `PUT /context/store` live test.
- **Affected Files:** `lib/features/dashboard/**`, `lib/features/credits/**`, `lib/features/warrants/**`, `lib/features/stores/**`, `lib/core/routing/app_router.dart`, `lib/core/network/endpoint_policy.dart`, `pubspec.yaml` (`flutter_custom_tabs`).
- **Security Controls:** Preserve `S07`/`S09`/`S10`; validate Custom Tabs handoff origin strictly to `https://ewarrant.co.tz`; never log handoff tokens.
- **Tests & DoD:** Unit/widget tests for Dashboard/Credits/Warrants repos & UI, Custom Tabs origin validator tests, `flutter analyze` = 0, live read-only Owner & Cashier verification on Pixel 7a.

### Milestone 3 — Customers, Product Catalog & Google Contacts
- **Scope:** `GET /customers` (`A047`), `GET /customer-suggestions` (`A048`), `GET /product-suggestions` (`A113`), plus Customer detail/create/edit/import/export (`A049`–`A052`) and Google Contacts (`A053`–`A055`) via `EXT-01`/`EXT-12` (or `web-session` interim).
- **Dependencies:** M2; `SCH-01`; `EXT-01` for native Customer CRUD.
- **Affected Files:** `lib/features/customers/**`, shared autocomplete widgets.
- **Security & Tests:** Redact phone numbers in logs; pagination/debounce/validation tests; `403` handling.

### Milestone 4 — Complete Warranty Lifecycle, QR Verification & On-Demand PDF/PNG
- **Scope:** Full `GET /warrants` (`A011`), `GET /warrants/form-options` (`A012`), idempotent `POST /warrants` (`A013`), camera IMEI/serial scanner (`A014`), single warrant detail/edit/void (`A015`–`A017`), QR scanner & verification (`A018`, Custom Tab now → native JSON + App Links once `EXT-10` + `assetlinks.json` ready), on-demand PDF generation/view/download/share (`A019`–`A020`), PNG export (`A021`), import (`A022`).
- **Dependencies:** M2, M3; staging env for `POST /warrants`; `EXT-04` (detail + on-demand PDF); `EXT-10` + final `applicationId` + `assetlinks.json` for native QR App Links.
- **Affected Files:** `lib/features/warrants/**`, `android/app/src/main/AndroidManifest.xml`, `pubspec.yaml` (`mobile_scanner`, `share_plus`, PDF viewer).
- **Security & Tests:** Strict UUID `Idempotency-Key` preservation on retry, `409` conflict handling, single-flight submit lock (prevents duplicate credit deduction), QR URL allowlist (`https://ewarrant.co.tz/[0-9a-f]{8}`).

### Milestone 5 — Sales & Quick Sale *(Parallelizable with M6 after M2/M3)*
- **Scope:** `GET /sales` (`A033`), idempotent `POST /sales` with `SaleItemInput` `anyOf` + optional auto-warrant (`A034`), pending sales (`A035`), past-sale days validation (`A036`).
- **Dependencies:** M2, M3; `SCH-01`; staging env; `EXT-09` for pending sales (or `web-session`).
- **Affected Files:** `lib/features/sales/**`.
- **Security & Tests:** `Idempotency-Key` UUID enforcement, `409`/`422` tests, cashier `View Sales`/`Create Sales` gating.

### Milestone 6 — Invoices, Receipts & Proformas *(Parallelizable with M5 after M2/M3)*
- **Scope:** `GET /invoices` (`A037`), idempotent `POST /invoices` (`A038`), detail/payment update/void/PDF share (`A039`–`A042`).
- **Dependencies:** M2, M3; `SCH-01`; `EXT-03` (`store_id >= 1` fix); `EXT-08` (detail/payment/PDF); staging env.
- **Affected Files:** `lib/features/invoices/**`.
- **Security & Tests:** `Idempotency-Key` UUID enforcement, `403` permission gating, PDF share tests.

### Milestone 7 — Stock, Inventory, Purchases, Pre-Purchases, Returns & Expenses
- **Scope:** Stock entitlement gate (`A023`), `GET /stock/products` (`A024`), idempotent `POST /stock/receipts` (`A025`), `GET /purchases` (`A027`), `GET /returns` (`A043`), `GET /finance/entries` (`A045`), plus unlocked Stock sub-modules (`A026`, `A028`–`A032`, `A044`, `A046`) via `EXT-09` or `web-session`.
- **Dependencies:** M2; `SCH-01`; `EXT-03` (`store_id >= 1` fix); unlocked Stock UI/API confirmation (`EXT-09`).
- **Affected Files:** `lib/features/inventory/**`.
- **Security & Tests:** Buying-price/profit redaction checks for cashiers, `Idempotency-Key` tests, entitlement gating tests.

### Milestone 8 — Stores & Business Settings *(Parallelizable with M9/M10 after M2)*
- **Scope:** Stores list/create/edit/logo upload/switch/merge (`A092`–`A096`), Business Settings & logo upload (`A097`–`A101`), Warrant Terms (`A102`–`A103`), Warrant Periods (`A104`–`A106`), `Warrant Products` toggle (`A112`).
- **Dependencies:** M2; `EXT-03` & `EXT-07` (interim `web-session` for CRUD/logo uploads).
- **Affected Files:** `lib/features/stores/**`, new `lib/features/settings/**`.
- **Security & Tests:** Typed `MERGE` confirmation guard, image size/MIME validation (PNG <= 2 MB), Owner-only access tests.

### Milestone 9 — Cashier Management & Granular Permissions
- **Scope:** Owner Cashier CRUD, store assignment, 23-permission grouped editor, activate/deactivate (`A059`–`A064`), plus full Cashier-side permission-aware UI gating and backend `403` handling across all modules.
- **Dependencies:** M2; `EXT-02` (official 23-permission key enum; interim `web-session` for Owner management).
- **Affected Files:** `lib/features/cashiers/**`, `lib/features/dashboard/presentation/cashier_dashboard_shell.dart`.
- **Security & Tests:** Verify zero client-only permission bypasses; test every `403` denial path.

### Milestone 10 — SMS, WhatsApp, Notifications, Templates & Support
- **Scope:** `GET /sms/campaigns` (`A066`), Bulk SMS 3-step composer (`A065`, `A067`), SMS Templates/Sender ID/Logs (`A107`–`A111`), WhatsApp status & replies (`A069`–`A071`), Support chat (`A072`–`A074`), `GET /notifications` & `POST /devices/push-token` FCM (`A075`–`A077`).
- **Dependencies:** M2; `SCH-01`; `EXT-05` & `EXT-12` (interim `web-session`); Firebase/FCM config.
- **Affected Files:** `lib/features/notifications/**`, new `lib/features/messaging/**`, `lib/features/support/**`.
- **Security & Tests:** Push token logout cleanup/disable, `Idempotency-Key` on SMS send, 11-char Sender ID validation tests.

### Milestone 11 — Credits, Subscriptions & Play-Policy Compliant Billing
- **Scope:** `GET /credits/balances` (`A080`), `GET /subscriptions/status` (`A083`), Credit History (`A081`), Packages catalog (`A084`), and Play-compliant credit/package purchasing (`A082`, `A085`).
- **Dependencies:** M2; `SCH-01`; `EXT-06`; **mandatory Google Play Billing policy & distribution decision**.
- **Affected Files:** `lib/features/credits/**`.
- **Security & Tests:** Never bypass Play Billing rules on Play Store builds; idempotent purchase state verification.

### Milestone 12 — Reports, Finance, Activity, Reviews & Public Profile
- **Scope:** `GET /reports/warrants` (`A086`), date/store-filtered reports, 7 analytical charts, CSV export (`A087`–`A089`), Activity audit logs (`A090`–`A091`), Customer Reviews (`A056`–`A058`), Public Business Profile (`A078`–`A079`).
- **Dependencies:** M2; `SCH-01`; `EXT-10` & `EXT-12` (interim `web-session`); `R-04` expiry counter fix confirmation.
- **Affected Files:** `lib/features/reports/**`, new `lib/features/reviews/**`, `lib/features/activity/**`.
- **Security & Tests:** Chart rendering & empty-state tests, CSV share tests, `403` Cashier report gating.

### Milestone 13 — Final Integration Gap Closure, Full QA & Google Play Release
- **Scope:** Replace any interim `web-session` flows where native `EXT-*` APIs have shipped, finalize production `applicationId`, deploy `/.well-known/assetlinks.json`, add end-to-end `integration_test/` suite, run release ProGuard/R8 & signing checks, Play Console Data Safety & Policy review, and full Owner + Cashier UAT on physical Android devices.
- **Dependencies:** M2–M12 complete; staging + production smoke tests green.
- **DoD:** Zero critical/high security findings, 100% Owner action parity (native or client-approved `web-session`), verified Cashier RBAC, signed AAB ready for Google Play internal/production track.

### Parallelization Opportunities
- After **Milestone 2** completes: **M3 (Customers)**, **M8 (Stores/Settings)**, **M9 (Cashiers)**, and **M10 (Notifications/Messaging)** can proceed in parallel.
- After **M3** completes: **M4 (Warrants)**, **M5 (Sales)**, and **M6 (Invoices)** can proceed in parallel.

---

## 13. Prioritized Next Implementation Tasks

1. **`TASK 006C` (Start Immediately — Safe Read-Only):** Integrate `GET /dashboard` (`Dashboard`), `GET /credits/balances` (`CreditBalances`), and read-only `GET /warrants` list into `OwnerDashboardShell` & `CashierDashboardShell`; complete live read-only **Cashier** login/context/refresh/logout smoke test on Pixel 7a; and capture sanitized `GET /warrants` & `Context` (Cashier) sample payloads.
2. **`TASK 006D` (Backend Schema + Web-Session Foundation):** Once backend confirms `POST /auth/web-session` response shape (`SCH-01`), implement hardened `WebSessionHandoffService` (Chrome Custom Tabs with strict origin validation and zero token logging) to unlock client-approved interim access to non-native Owner modules.
3. **`TASK 006E` (Customers & Suggestions Read-Only):** Integrate `GET /customers`, `GET /customer-suggestions`, and `GET /product-suggestions` (`SCH-01`).
4. **`TASK 006F` (QR Scanner + Public Verification + On-Demand PDF/PNG):** Implement camera QR scanner (`https://ewarrant.co.tz/{hash}` Custom Tab fallback immediately, native JSON + App Links once `EXT-10` + `assetlinks.json` ready) and on-demand PDF view/download/share once `EXT-04` ships.

---

## 14. Risks and Unresolved Client/Backend Questions

| Risk / Question | Impact | Required Action |
|---|---|---|
| **No Staging Environment Documented** | Blocks safe testing of all 5 write endpoints (`PUT /context/store`, `POST /warrants`, `/stock/receipts`, `/sales`, `/invoices`) | Client must provision staging `/api/v1` base URL + test Owner & Cashier accounts |
| **Untyped OpenAPI Payloads (`SCH-01`)** | 13 list endpoints + 10 `SuccessResponse` endpoints (`POST /auth/web-session`, `GET /warrants/form-options`, etc.) lack schemas | Backend must supply sanitized sample JSON or typed OpenAPI v1.1 |
| **Missing Native CRUD & PDF/QR Endpoints (`EXT-01`–`EXT-12`)** | 70 of 114 Owner actions require either new native APIs or `web-session` handoff | Confirm delivery schedule for P1 extensions (`EXT-01`–`EXT-04`, `EXT-10`) |
| **Google Play Billing Policy (Selcom vs Play Billing)** | Play Store rejection risk if digital credits/subscriptions bypass Play Billing | Confirm Play Store billing architecture before wiring `A082`/`A085` |
| **Single-Location `store_id >= 1` Constraint** | Single-location merchants (`active_store_id: null`) may fail validation on `POST /stock/receipts` & `POST /invoices` | Backend confirmation / schema fix (`EXT-03`) |
| **Cashier Exact `role` & 23 `permissions[]` Strings** | Cashier UI gating & live login unverified | Run read-only Cashier smoke check + request official 23-key enum |
| **Android `applicationId` & `assetlinks.json` (`404`)** | Blocks Play Store release & verified Android App Links | Finalize production package ID and deploy `/.well-known/assetlinks.json` |
| **Unlocked Stock Dashboard, Public Profile, Warrant Products & PNG Export** | Not visible in unfunded demo account / reference clone | Client/backend walkthrough or specification required before native UI |

---

## 15. Final Acceptance Criteria for Complete Owner Parity

`ewarrant_mobile` achieves **Complete Business Owner Functional Parity** only when ALL criteria below are verified:

1. **100% Action Coverage:** Every one of the **114** Business Owner actions across all **26** modules is fully usable end-to-end (natively via documented `/api/v1` APIs, or via hardened `POST /auth/web-session` where client-approved pending backend expansion) with **zero** dead placeholders or mock screens.
2. **Real Backend Persistence & Validation:** Every read and write workflow persists to the backend, enforces `Idempotency-Key` UUIDs on mutations, maps `422` field errors cleanly, and handles `401`/`403`/`409`/`429` without corrupting state.
3. **QR & On-Demand PDF/PNG Parity:** Merchants can scan/verify QR certificates and generate, view, download, and share on-demand warranty PDFs (and PNGs) cleanly on Android without requiring permanent server-side PDF storage.
4. **Cashier RBAC Integrity:** Cashiers can log in and perform only backend-authorized actions across assigned store(s), with server-enforced `403` handling and `buying_price`/`profit` redaction preserved.
5. **Security Invariants Preserved:** All Task 005A–005D and 006A-R1/R2 controls (`S-01`–`S10`), zero-redirect transport, encrypted Keystore storage, and PII/token log redaction remain intact and regression-tested.
6. **Google Play Compliance & Quality Gate:** Final production `applicationId`, Play-compliant billing flow, `flutter analyze` = 0, full unit/widget/integration test suite passing, and signed release AAB verified on Android hardware.
