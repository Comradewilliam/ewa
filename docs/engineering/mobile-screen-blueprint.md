# Flutter Mobile Screen & Navigation Blueprint

**Project:** eWarrant Native Android Application (Flutter)  
**Design Approach:** Mobile-first workflow architecture (strictly avoiding a 1:1 port of the 23-item desktop sidebar).

> [!NOTE]
> **PROPOSED MOBILE UX DESIGN:** The Owner five-tab navigation, Cashier permission-scoped navigation, Operations Hub, and Quick Action Sheet defined in this blueprint are **proposed mobile UX design recommendations pending prototype and client approval**—they are **not** client-approved requirements. Furthermore, all flows requiring locked/untested modules (`Stock Dashboard` sub-screens, `Public Profile`, `Warrant Products`, Cashier-scoped screens, and Public Verification UI) are modular placeholders pending official API specs and live walkthroughs.

---

## 1. Mobile Navigation Architecture *(PROPOSED MOBILE UX DESIGN)*

Desktop eWarrant uses a 23-item vertical sidebar organized into 4 groups. On a mobile phone (`360dp`–`412dp` width), a 23-item drawer is slow for counter staff. As a **proposed mobile UX design** (pending prototype approval), Flutter can consolidate these into a **3-tier mobile-first shell** (Owner 5-tab navigation, Operations Hub, Quick Action Sheet, and Cashier navigation):

```mermaid
flowchart TD
    Root[Session Check] -->|Unauthenticated| AuthShell[Public & Auth Shell]
    AuthShell --> Login[Login]
    AuthShell --> Register[Owner Register]
    AuthShell --> Forgot[Forgot Password]
    AuthShell --> Verify[Public QR / Code Verify]

    Root -->|Authenticated Business Owner| OwnerShell[Owner Bottom Nav Shell]
    OwnerShell --> OTab1[Tab 1: Home / Dashboard]
    OwnerShell --> OTab2[Tab 2: Warrants]
    OwnerShell --> OTab3[Tab 3: Operations Hub]
    OwnerShell --> OTab4[Tab 4: Messaging]
    OwnerShell --> OTab5[Tab 5: Manage]
    OwnerShell -.-> FAB[Quick Action Sheet: + Warrant / Quick Sale / Document]

    Root -->|Authenticated Cashier| CashierShell[Cashier Permission-Scoped Shell]
    CashierShell --> CTab1[Tab 1: Home / Branch KPIs]
    CashierShell --> CTab2[Tab 2: Warrants - if View/Create Warrant]
    CashierShell --> CTab3[Tab 3: Sales & Stock - if permitted & unlocked]
    CashierShell --> CTab4[Tab 4: Customers / Account]
```

### Top App Bar (Shared When Authenticated)
- **Store Context Pill:** Tapping opens a bottom sheet (`All Stores` / Branch list) for Business Owners and multi-store Cashiers; rendered as a static read-only branch badge for single-store Cashiers or single-location businesses (`0` stores).
- **Credit Balance Chip:** Shows `Warrant Credits` (`0` = red warning badge, tapping navigates to `Credits`).
- **Support / Notification Bell:** Badged from `GET /api/notifications/state` (`support.unread` + `sender_id.unread`).

---

## 2. Screen Inventory by Shell & Flow

### 2.1 Public & Authentication Screens
| Screen ID | Mobile Screen Title | Target Roles | Entry Point | Core Mobile Components & Behavior | Evidence Basis |
|---|---|---|---|---|---|
| `SCR-AUTH-01` | **Splash & Connectivity Gate** | All | App launch | Checks network interface state (`connectivity_plus`) + backend reachability + stored auth credential validity (per official auth contract); routes to Login or Role Shell. | `Client Confirmed` (Online-only) |
| `SCR-AUTH-02` | **Login** | Unauthenticated | App launch / Logout | TZ phone input, password field w/ eye toggle, single-flight `Login` button, `Forgot password?`, `Register as Business Owner`, prominent **Verify Warranty (QR / Code)** public action card. | `VIDEO DIRECTLY OBSERVED` (`00:00`) + `Client Confirmed` |
| `SCR-AUTH-03` | **Register Business Owner** | Unauthenticated | Login CTA | Scrollable form: Full Name, Phone, Business Name, Region selector, Gender selector, Password (`>= 6`). | `SCREENSHOT OBSERVED` + `FRONTEND SOURCE REFERENCE` |
| `SCR-AUTH-04` | **Forgot Password** | Unauthenticated | Login link | Phone number recovery flow (pending exact OTP/reset API confirmation). | `SCREENSHOT OBSERVED` |
| `SCR-VER-01` | **Public Warranty Scanner & Lookup** | Public / All | Login CTA / Deep link `ewarrant.co.tz/...` | **Proposed native camera QR scanner (`mobile_scanner`)** + manual certificate/serial input + torch toggle. *(Landing page hero at `08:04` is a static marketing mockup, not a live scanner.)* | `Client Confirmed` (concept) + `PRODUCTION NETWORK CONFIRMED` (HAR 3 public URL/hash) + `PROPOSED MOBILE UX DESIGN` |
| `SCR-VER-02` | **Public Warranty Certificate Detail** | Public / All | Scan / Lookup result | Merchant header, Active/Expired badge, product/serial/dates, collapsible terms, optional customer review submission (if business enabled and API exists). | `NOT VISIBLE` (actual verification UI & review form never demonstrated in video; `06:32` showed settings checkbox only) / `UNKNOWN` |

### 2.2 Business Owner & Shared Operational Tabs
| Screen ID | Mobile Screen Title | Target Roles | Navigation Tab / Parent | Core Mobile Components & Behavior | Evidence Basis |
|---|---|---|---|---|---|
| `SCR-DASH-01` | **Executive Dashboard** | Owner, Cashier (scoped) | Tab 1: `Home` | Non-blocking zero-credit warning banner, horizontal date-preset chips + custom sheet, 2x2 KPI grid (`Warrants`, `Active`, `SMS Credits`, `Warrant Credits`), `Financial Summary` card, `Quick Actions` grid, `Business Info` card. | `VIDEO DIRECTLY OBSERVED` (`00:06`–`00:36`) |
| `SCR-WAR-01` | **Warrants Directory** | Owner, Cashier (`View Warrants`) | Tab 2: `Warrants` | Date filter chips, compact KPI strip (including `Public Link Opens`), search bar, sort/filter sheet, paginated certificate cards (`Status` badge, Customer, Product, Expiry), swipe/menu for View/Edit/PDF/PNG/Share/Void. | `VIDEO DIRECTLY OBSERVED` (`00:38`) + `SCREENSHOT OBSERVED` (`191220.png`) |
| `SCR-WAR-02` | **Issue New Warranty** | Owner, Cashier (`Create Warrant`) | Quick `+` / `Warrants` | 3-step or sectioned mobile form: (1) Product autocomplete + Price + Qty + Serial/IMEI **camera barcode scan button**; (2) Customer phone autocomplete + Name + Region; (3) Warranty Period dropdown + Terms preview + Notes; single-flight `Issue Warranty` lock. | `SCREENSHOT OBSERVED` + `FRONTEND SOURCE REFERENCE` (`create-warrant.php`, `app.js`) |
| `SCR-WAR-03` | **Warrant Detail & Share** | Owner, Cashier (`View Warrants`) | `SCR-WAR-01` row tap | Full certificate card preview, link-open count, PDF/PNG export & native Android share sheet, edit/void actions (if permitted). | `SCREENSHOT OBSERVED` (`191220.png`) |
| `SCR-OPS-01` | **Operations Hub** *(PROPOSED MOBILE UX DESIGN)* | Owner, Cashier (scoped) | Tab 3: `Operations` | Proposed tile grid linking to `Stock Dashboard` (`New` / `Locked` badge if unpurchased), `Invoices & Documents`, `Customers`, `Warrant Products` (visible only if `Business Settings` toggle enabled), `Customer Reviews`. | `PROPOSED MOBILE UX DESIGN` (mapping modules from `VIDEO DIRECTLY OBSERVED`) |
| `SCR-INV-01` | **Stock Dashboard / Entitlement Gate** | Owner, Cashier (`View Stock`) | `Operations Hub` | If locked: renders observed `Unlock Stock Dashboard for free` card with `Buy Credits` CTA (`00:52`). Complete backend entitlement rule is **`UNKNOWN / REQUIRES CLIENT CONFIRMATION`**. If unlocked (once APIs documented): modular stock overview, sales, returns, purchases, expenses. | `VIDEO DIRECTLY OBSERVED` (`00:52`, locked state only; unlocked UI `NOT VISIBLE`) |
| `SCR-DOC-01` | **Invoices & Documents** | Owner, Cashier (`View Invoices` / `Create Invoice`) | `Operations Hub` / Quick `+` | 4-metric summary (`Documents`, `Billed`, `Balance Due`, `Receipts`), Type (`Invoice`/`Receipt`/`Proforma`) & Status chips, document cards, `+ New Document` form, `Quick Sale` modal/screen. | `VIDEO DIRECTLY OBSERVED` (`01:08`) + `SCREENSHOT OBSERVED` |
| `SCR-CUST-01` | **Customers Directory** | Owner, Cashier | `Operations Hub` | Searchable paginated customer cards, `+ Add customer` bottom sheet (`Full name *`, `Phone *`, `Email`, `Notes` — modal opened in video without saving), `Google Contacts` import card, export/import triggers. | `VIDEO DIRECTLY OBSERVED` (`01:14`–`01:36`, save not executed) |
| `SCR-CUST-02` | **Customer Detail** | Owner, Cashier | `SCR-CUST-01` tap | Customer contact header with tap-to-call (`tel:`), notes edit, linked warranty certificates list. | `SCREENSHOT OBSERVED` (`191041.png`) |
| `SCR-CUST-03` | **Google Contacts Import** | Owner | `Operations Hub` / `Settings` | Connection status card, `Connect Google` flow (WebView/Custom Tab pending API check), 4-step guide, link to Bulk SMS. | `VIDEO DIRECTLY OBSERVED` (`01:40`) |
| `SCR-REV-01` | **Customer Reviews** | Owner | `Operations Hub` | 4 rating KPIs (`Average Rating`, `Reviews`, `Needs Follow-up`, `Contact Allowed`), filterable review cards. | `VIDEO DIRECTLY OBSERVED` (`01:54`) |
| `SCR-PROD-01` | **Warrant Products** *(Conditional)* | Owner, Cashier (`View Products`) | `Operations Hub` (when enabled) | Product catalog CRUD & search (UI structure `REQUIRES LIVE WEBSITE VERIFICATION`). | `VIDEO DIRECTLY OBSERVED` (`06:26`) |

### 2.3 Messaging Tab (`Tab 4: Messaging`)
| Screen ID | Mobile Screen Title | Target Roles | Parent | Core Mobile Components & Behavior | Evidence Basis |
|---|---|---|---|---|---|
| `SCR-MSG-01` | **Messaging Hub** | Owner, Cashier (per toggles) | Tab 4: `Messaging` | Segmented/card hub for `Bulk SMS`, `WhatsApp`, `SMS Logs`, `Support Chat`, `SMS Templates`, and `Sender ID` (with lock badge if gated). | `VIDEO DIRECTLY OBSERVED` |
| `SCR-MSG-02` | **Bulk SMS Composer** | Owner, Cashier (`Send Marketing Sms`) | `Messaging Hub` | Mobile 3-step stepper (`1. Message & Templates` -> `2. Recipients: My Customers [All/Gmail/Not Gmail] or Custom` -> `3. Preview & Credit Check`), plus tabs for `Campaigns`, `Message Logs`, `Buy SMS Credits`. | `VIDEO DIRECTLY OBSERVED` (`02:38`–`02:56`) |
| `SCR-MSG-03` | **WhatsApp Channel & Replies** | Owner | `Messaging Hub` | Credit & `Active` status card (`en / ewarrantenglish`, `100 TZS`), searchable `Customer Replies` feed. | `VIDEO DIRECTLY OBSERVED` (`02:58`) |
| `SCR-MSG-04` | **SMS Logs** | Owner, Cashier (`View Sms Logs`) | `Messaging Hub` | Searchable log cards backed by `GET /api/sms/logs`, color-coded `sent`/`failed` pills, expandable full message text. | `PRODUCTION NETWORK CONFIRMED` (HAR 3) |
| `SCR-MSG-05` | **SMS Templates** | Owner, Cashier (`Manage Sms Templates`) | `Messaging Hub` / `Manage` | 4 expandable template editors (`Warrant Customer/Owner`, `Document Customer/Owner`) with tappable `{{variable}}` token chips & `Reset to Default`. | `VIDEO DIRECTLY OBSERVED` (`07:04`) |
| `SCR-MSG-06` | **Sender ID Request** | Owner | `Messaging Hub` / `Manage` | Lock notice if no Warrant/SMS package purchased; 11-char form (`Letters, numbers, spaces, hyphens`) + `Recent Requests & Replies`. | `VIDEO DIRECTLY OBSERVED` (`07:14`) |
| `SCR-SUP-01` | **Support Chat** | Owner | `Messaging Hub` / Top Bell | Thread list & chat screen synced with `notifications.support` *(video showed historical messages with static double-check icons; sending and live receipt updates not executed)*. | `VIDEO DIRECTLY OBSERVED` (`03:22`) + `PRODUCTION NETWORK CONFIRMED` (`notifications.support`) |

### 2.4 Management, Billing, Staff & Settings Tab (`Tab 5: Manage`)
| Screen ID | Mobile Screen Title | Target Roles | Parent | Core Mobile Components & Behavior | Evidence Basis |
|---|---|---|---|---|---|
| `SCR-BILL-01` | **Credits & Top-Up** | Owner, Cashier (`Purchase Credits`) | `Manage` / Credit Chip | Balance cards (`Warrant/Invoice`, `SMS`, `WhatsApp`), Selcom top-up calculators (`70 TZS` / `100 TZS`, min `100`), TZ phone input, USSD push initiation modal (`Tunasubiri malipo`), `Credit History` ledger. *(USSD initiation only observed; payment completion & Google Play billing policy compliance `REQUIRES CLIENT CONFIRMATION`.)* | `VIDEO DIRECTLY OBSERVED` (`03:40`, `05:02`, initiation only) |
| `SCR-BILL-02` | **Credit Packages (Subscriptions)** | Owner | `Manage` / `Public Profile` gate | Vertically stacked 1, 6 (`Popular`), and 12-month bundle cards (`TZS 19,000 / 90,000 / 144,000`), `Lipia package` USSD flow. *(Subject to distribution channel & Google Play billing policy check.)* | `VIDEO DIRECTLY OBSERVED` (`03:52`–`05:10`, initiation only) |
| `SCR-STF-01` | **Cashiers Management** | Owner only | `Manage` | Searchable cashier cards + `+ Add Cashier` sheet *(modal/creation flow & Cashier login `NOT VISIBLE` in video)*. | `VIDEO DIRECTLY OBSERVED` (`02:02`, list only) |
| `SCR-STF-02` | **Cashier Permissions Detail** | Owner only | `SCR-STF-01` row tap | Groups the **23 permission toggles** into collapsible mobile categories (`Warrants`, `Invoices & Sales`, `Stock & Expenses`, `Messaging`, `Reports & Settings`) + assigned stores + active toggle. | `VIDEO DIRECTLY OBSERVED` (`02:02`–`02:36`) |
| `SCR-STR-01` | **Stores & Merge** | Owner only | `Manage` | Store cards + `Add Store` sheet (branding checkbox + PNG logo picker) + `Merge Stores` confirmation dialog (`Type MERGE to confirm`). *(Both modals opened and closed without submitting in video.)* | `VIDEO DIRECTLY OBSERVED` (`05:50`–`06:20`, modals unsubmitted) |
| `SCR-REP-01` | **Warrant Reports** | Owner, Cashier (`View Financial Reports`) | `Manage` | Date preset bar, `Export CSV` share, `Warrant Detail` card list, charts (`fl_chart`) for Products, Gender, Customer Type, Store Performance, Region, Credit Flow, Monthly Trend. | `VIDEO DIRECTLY OBSERVED` (`05:14`–`05:38`) |
| `SCR-ACT-01` | **Activity Audit Log** | Owner, Cashier (`View Activity Logs`) | `Manage` | Chronological audit timeline (`login`, `logout`, `permission_updated`, `credit_purchase_initiated`, etc.). | `VIDEO DIRECTLY OBSERVED` (`05:40`) |
| `SCR-SET-01` | **Business Settings** | Owner, Cashier (`Manage Business Profile`) | `Manage` | Grouped settings form (profile/logo, cashier buying-price & profit visibility, `Show Warrant Products`, `Maximum Past Sale Days`, notification channel/recipients, public review toggle). | `VIDEO DIRECTLY OBSERVED` (`06:26`–`06:34`) |
| `SCR-SET-02` | **Warrant Terms & Periods** | Owner, Cashier (`Manage Warranty Terms`) | `Manage` | Terms rich-text editor (`Save Terms`) and Preset/Custom Warranty Periods manager (`+ Add Preset`, `+ Add Custom`, delete). | `VIDEO DIRECTLY OBSERVED` (`06:36`–`07:02`) |
| `SCR-PUB-01` | **Public Profile / Subscription Gate** | Owner | `Manage` | Shows `Subscription required` lock card linking to `SCR-BILL-02` until active package; editable public profile once unlocked & documented. | `VIDEO DIRECTLY OBSERVED` (`03:30`) |

---

## 3. Shared Mobile Components Library (`lib/shared/widgets/`)

1. **`EwConnectivityBanner`:** Persistent amber/red status bar displayed whenever `connectivity_plus` detects no network interface or real API network-error/reachability checks detect backend unavailability; disables online mutation CTAs when offline. (`connectivity_plus` alone is not treated as proof of eWarrant API reachability.)
2. **`EwSingleFlightButton`:** Primary action button that locks taps immediately on press, renders a circular spinner, and unlocks only upon response or exception (prevents duplicate warrants, sales, and credit charges).
3. **`EwEntitlementGateCard`:** Standardized lock card displaying entitlement rule (`Stock Dashboard`, `Public Profile`, `Sender ID`) with a direct navigation CTA (`Buy Credits` / `View Packages`).
4. **`EwDateRangeBar` & `EwDateFilterSheet`:** Horizontal scrollable preset chips (`Today`, `Yesterday`, `This Month`, etc.) plus modal date-range picker.
5. **`EwBarcodeScanField`:** Text input paired with a camera icon launching `mobile_scanner` with torch toggle for IMEI/serial/barcode capture.
6. **`EwStatusBadge` & `EwKpiCard`:** Standardized brand-themed cards (`#1E3675` Navy / `#F8D800` Yellow) using `Barlow` typography.
7. **`EwErrorStateView` & `EwSkeletonLoader`:** Unified error recovery panel (401/403/5xx/Network timeout with `Retry` button) and shimmer/skeleton loaders.
