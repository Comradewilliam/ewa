# Ordered Development Backlog

**Project:** eWarrant Native Android Application (Flutter)  
**Policy:** Tasks are ordered strictly by dependency and priority (`P0` -> `P4`). **No arbitrary calendar dates or duration estimates are included** because official backend API documentation, staging access, and unlocked module specs are not yet delivered.

---

## Priority Definitions
- **P0 — Backend Integration & Policy Blockers:** Mandatory client/backend deliverables required before **production API integration** or **module-specific live testing** can begin. *(Does not block P1 Flutter foundation scaffolding, theme, local UI kit, or mocked unit/widget tests.)*
- **P1 — Application Foundation:** Flutter project setup, design system, core network/error/connectivity layers, provisional auth shell, and public verification entry. *(Unblocked by missing multi-store sample data, unlocked Stock Dashboard, or testing credits.)*
- **P2 — Core Business Functionality:** Authentication, Dashboard, Warrants lifecycle, Public QR Verification, Customers, Invoices/Quick Sales, and Cashiers/Stores basics. *(Requires P0 API/auth specs for backend wiring; transaction and multi-store testing additionally require testing credits and multi-store data.)*
- **P3 — Secondary Functionality:** Messaging (`Bulk SMS`, `WhatsApp`, `Templates`, `Sender ID`, `SMS Logs`), Billing (`Credits`, `Credit Packages`), `Stock Dashboard` (unlocked inventory testing requires unlocked Stock account & specs), `Reports`, `Activity`, `Support`, `Reviews`, `Google Contacts`, `Public Profile`, `Warrant Products`, `Settings/Terms/Periods`.
- **P4 — Optional Future Enhancements:** Unapproved post-MVP features excluded from initial scope.

---

## P0: Technical Blockers (Must Clear Before API Integration)

| ID | Task | Objective | Dependencies | Required API Capabilities | Acceptance Criteria | Testing Requirements |
|---|---|---|---|---|---|---|
| **T-P0-01** | **Obtain Official REST API Documentation** | Acquire verified OpenAPI/Swagger or Postman collection for all mobile-supported modules. | None | All JSON API contracts (auth, dashboard, warrants, stock, billing, etc.) | Every active module maps to a verified endpoint URL, HTTP method, request body, response schema, and error format (including whether `403` distinguishes permission vs entitlement). | Contract verification against staging responses. |
| **T-P0-02** | **Confirm Mobile Authentication Contract** | Establish how Flutter authenticates (Bearer JWT vs token vs session cookie), `401` expiry/refresh/reauth rules, and whether role/23 permissions/store scope come from login or a separate profile/context endpoint. | T-P0-01 | Mobile login, optional refresh/profile/context, logout endpoints | Written sign-off on auth headers, credential lifetime, and `401` refresh/re-login behavior. | Manual curl/Postman verification across Owner & Cashier roles. |
| **T-P0-03** | **Provision Staging Environment & Test Resources** | Obtain non-production/staging Base URL, dedicated Business Owner account (2+ stores for multi-store testing, unlocked Stock Dashboard for unlocked inventory testing, active Subscription), Cashier account, and testing credits for transaction testing. | None | Staging API URL + test accounts | Engineers can test Owner, multi-store, Cashier permissions, unlocked stock/profile, and credit transactions without risking live merchant data. *(Does not block P1 Flutter shell init.)* | Verify all test credentials authenticate cleanly. |
| **T-P0-04** | **Resolve Billing, Gateway & Entitlement Rules** | Confirm Selcom USSD completion/polling contract, TZ phone validation (`06x` vs `07x`), intended Android distribution channel, whether in-app purchases or consumption-only is required, Google Play Billing policy compliance (`answer/9858738`, `answer/10281818`), and exact Stock entitlement & SMS/WhatsApp trigger rules. | T-P0-01 | Credits/Packages checkout APIs + Warrant SMS/WhatsApp side effects | Clear policy-compliant decision on Play Store vs direct distribution / in-app Selcom vs consumption-only, and verified phone/entitlement rules. | Sandbox checkout completion & status transition test. |

---

## P1: Application Foundation

| ID | Task | Objective | Dependencies | Required API Capabilities | Acceptance Criteria | Testing Requirements |
|---|---|---|---|---|---|---|
| **T-P1-01** | **Initialize Flutter Project & CI Hygiene** | Scaffold Flutter Android project (`ewa/`), configure linting, flavor/env base URLs, `Barlow` typography, `#1E3675` / `#F8D800` Material 3 theme, and branding assets. | Engineering Lead Approval | None (uses Base URL config) | App compiles cleanly for Android debug/release with flavor configs and zero hardcoded credentials. | `flutter analyze` & widget smoke test pass. |
| **T-P1-02** | **Implement Core Network, Connectivity & Error Layer** | Build `Dio` client, provisional `AuthInterceptor`, `RetryInterceptor` (GET-only), `ErrorInterceptor`, `connectivity_plus` interface monitor + real API reachability/network-error handling, and `flutter_secure_storage` wrapper. | T-P1-01 | Confirmed auth header strategy (T-P0-02) for live wiring | Interface banner reacts accurately without equating `connectivity_plus` to API reachability; GET retries work 3x; POST mutations never auto-retry; `401`/`403` handled per contract. | Unit tests with `MockAdapter` covering network timeouts, 401, 403, 422, and 500 cases. |
| **T-P1-03** | **Implement GoRouter Navigation & Capability Guards** | Build **proposed mobile UX design** shells (`Auth/Public`, `Owner 5-Tab Shell`, `Operations Hub`, `Quick Action Sheet`, `Cashier Permission-Scoped Shell`) pending prototype approval, plus 23-permission/entitlement guard controller. | T-P1-01 | Login or session/profile role, permission keys, store list, entitlement flags | Unauth users see Login/Public Verify; Owner sees proposed shell; Cashier tabs hide/lock unpermitted routes. | Unit tests across permission combinations + GoRouter redirect widget tests. |
| **T-P1-04** | **Build Reusable Mobile UI Kit** | Create shared `EwSingleFlightButton`, `EwKpiCard`, `EwStatusBadge`, `EwEntitlementGateCard`, `EwDateRangeBar`, `EwBarcodeScanField`, and `EwErrorStateView`. | T-P1-01 | None | All shared components render responsively across small/medium Android viewports without overflow. | Golden/Widget tests including single-flight tap lock test. |

---

## P2: Core Business Functionality

*(Note: Capability IDs `API-01`..`API-19` below are internal requirement identifiers, not verified endpoint URLs.)*

| ID | Task | Objective | Dependencies | Required API Capabilities | Acceptance Criteria | Testing Requirements |
|---|---|---|---|---|---|---|
| **T-P2-01** | **Authentication, Registration & Forgot Password** | Implement Login (Phone + Password), Owner Registration, Forgot Password, and Logout flows. | T-P0-02, T-P1-02, T-P1-03 | `API-01`, `API-02`, `API-03` | Existing Owner and Cashier website accounts sign in, persist encrypted session, and log out cleanly. | Widget + Integration test (`Login -> Home -> Logout`). |
| **T-P2-02** | **Public QR Warranty Verification** | Implement unauthenticated proposed camera QR scanner (`mobile_scanner`), manual hash/serial lookup, certificate card viewer (unverified web UI), and public review submission (if API exists). | T-P1-02, T-P1-04 | `API-09` | Accessible from Login without auth; scans QR/enters code and renders live certificate status and terms once public verification API is confirmed. | Widget tests + camera fallback unit tests + live public link verification. |
| **T-P2-03** | **Executive Dashboard, Store Switcher & Notifications** | Implement Dashboard KPIs, date filters (`Today`..`All Time` + custom), Financial Summary, Store branch switcher, non-blocking zero-credit alert, and foreground notification badge polling (`GET /api/notifications/state`). | T-P2-01 | `API-05`, `API-06`, confirmed `/api/notifications/state` | Filters update metrics accurately; Store switcher reflects Owner vs single/multi-store Cashier rules; unread badge updates. | Unit + Provider tests for date filter & notification polling lifecycle. |
| **T-P2-04** | **Warrants Directory, Issue Warrant & Certificate Share** | Implement paginated Warrant cards, date/search/sort filters, Issue Warrant form (product/customer autocomplete + camera barcode/IMEI scan + period + terms + single-flight lock), and PDF/PNG native share. | T-P2-03 | `API-07`, `API-08`, `API-10`, `API-11` | Warrant creation deducts 1 credit (or respects zero-credit block), prevents duplicate submit, and shares PDF/PNG cleanly. | Unit/Widget double-submit lock tests + staging E2E issuance test. |
| **T-P2-05** | **Customer Directory & CRM** | Implement searchable Customer cards, Add/Edit customer sheet, customer warrant history detail, and tap-to-call/WhatsApp helpers. | T-P2-01 | `API-10` | Users can browse, search, add, and update customers with phone deduplication handling. | Unit + Widget tests. |
| **T-P2-06** | **Invoices, Documents & Quick Sales** | Implement Invoices KPIs, type (`Invoice`/`Receipt`/`Proforma`) & status filters, document creation, Quick Sale flow (respecting `Maximum Past Sale Days`), and PDF sharing. | T-P2-04, T-P2-05 | `API-13` | Authorized users can view, filter, and create commercial documents/quick sales and share receipts. | Unit + Widget validation tests (`Maximum Past Sale Days`). |
| **T-P2-07** | **Cashiers & Multi-Store Management (Owner)** | Implement Cashier CRUD, grouped 23-permission switch UI, Store CRUD (logo upload & warrant branding), and `Merge Stores` (`MERGE` confirmation). | T-P2-01 | `API-06`, `API-14` | Owner can create cashiers, toggle all 23 permissions with instant persistence, add stores, and merge stores safely. | Widget + Integration permission toggle test verified against Cashier session. |

---

## P3: Secondary Functionality

| ID | Task | Objective | Dependencies | Required API Capabilities | Acceptance Criteria | Testing Requirements |
|---|---|---|---|---|---|---|
| **T-P3-01** | **SMS Logs, Templates & Sender ID** | Implement SMS Logs (`GET /api/sms/logs`), 4 `{{variable}}` SMS Templates editors (`Reset to Default`), and Sender ID Request (respecting package lock). | T-P2-01 | Confirmed `GET /api/sms/logs`, `API-15` | Logs load/search via verified endpoint; templates save/reset cleanly; Sender ID shows lock banner until unlocked. | Unit tests on `SmsLogDto` (HAR 3 payload) + Widget tests. |
| **T-P3-02** | **Bulk SMS Composer & Campaigns** | Implement 3-step Bulk SMS campaign builder (Message/Templates, `My Customers` Gmail filters / `Custom` recipients, Preview & Credit safety check), plus `Campaigns` & `Message Logs` tabs. | T-P2-05, T-P3-01 | `API-15` | Live character/credit count matches backend; single-flight `Send Campaign` prevents duplicate broadcasts. | Unit tests for SMS segment/credit calculator + Widget tests. |
| **T-P3-03** | **WhatsApp Channel, Reviews & Support Chat** | Implement WhatsApp status & `Customer Replies` feed, `Customer Reviews` feed, and two-pane/mobile `Support` chat synced with notification badges. | T-P2-03 | `API-16`, `API-05` | Support badge unread count clears when viewing messages; WhatsApp replies & reviews load cleanly. | Widget & Repository tests. |
| **T-P3-04** | **Credits, Packages & Selcom Checkout** | Implement Warrant/SMS/WhatsApp credit balances, `Credit History`, and—only if confirmed compliant with distribution channel & Google Play billing policy (`answer/9858738`, `answer/10281818`)—Selcom top-up & 1/6/12-month package flows (`Tunasubiri malipo` initiation + completion polling). | T-P0-04, T-P2-01 | `API-17` | Validated phone formats trigger payment initiation, poll completion accurately, and reflect updated credits/entitlements once confirmed. | Unit tests for phone validator + sandbox payment completion test. |
| **T-P3-05** | **Stock Dashboard & Inventory Sub-Modules** | Implement observed locked gate screen (`Unlock Stock Dashboard for free`) and—once exact backend entitlement rule & unlocked Stock APIs are confirmed—Stock, Purchases, Pre-Purchase Approvals, Sales, Pending Sales, Returns, `Mkeka`, Transfers, and Expenses modules. | T-P0-01, T-P0-03, T-P2-01 | `API-12` | Locked accounts see unlock CTA; unlocked accounts & permitted Cashiers operate all documented inventory workflows (testing requires unlocked Stock account). | Role-scoped tests verifying Cashier 8 inventory permissions. |
| **T-P3-06** | **Warrant Reports & Activity Audit Logs** | Implement `Warrant Reports` (`fl_chart` analytics, 16-column detail view, CSV share) and chronological `Activity` audit logs. | T-P2-04 | `API-18` | Charts, date filters, CSV export, and audit events (`login`, `permission_updated`, etc.) render accurately. | Unit + Widget chart rendering tests. |
| **T-P3-07** | **Settings, Terms, Periods, Products, Google Contacts & Public Profile** | Implement `Business Settings` (including hidden `Warrant Products` toggle & cashier buying-price/profit visibility), `Warrant Terms`, `Warrant Periods`, `Warrant Products` page, `Google Contacts` import, and `Public Profile` (gate + unlocked editor). | T-P0-01, T-P2-01 | `API-04`, `API-10`, `API-11`, `API-19` | Settings sync across navigation/forms; Public Profile respects subscription entitlement; Warrant Periods update Create Warrant options. | Widget & end-to-end settings propagation tests. |

---

## P4: Optional Future Enhancements *(Out of Approved Initial Scope)*

- **T-P4-01:** Biometric quick-unlock (`local_auth`) for session resumption.
- **T-P4-02:** Bluetooth ESC/POS thermal printer support (58mm/80mm receipts/warranty slips).
- **T-P4-03:** Firebase Cloud Messaging (FCM) push notifications replacing foreground polling.
- **T-P4-04:** Native Android device phonebook picker (`READ_CONTACTS`) as alternative/supplement to Google Contacts cloud import.
