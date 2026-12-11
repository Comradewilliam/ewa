# User Roles & Granular Permissions Matrix

**Project:** eWarrant Native Android Application (Flutter)  
**Sources Reconciled:** Client Requirements (`Client Confirmed`), `Screenshot 2026-11-11 190853.png` (`SCREENSHOT OBSERVED`), `Recording 2026-11-25 014140.mp4` (`02:02`–`02:36`, `06:26`–`06:34`, `VIDEO DIRECTLY OBSERVED`), HAR 2/3 (`PRODUCTION NETWORK CONFIRMED`), `assets/js/app.js` (`FRONTEND SOURCE REFERENCE`).

> [!WARNING]
> **Critical Testing Disclaimer:** All live HAR captures and both desktop/video walkthroughs were executed exclusively under a **`Business owner`** session (`"role": "business_owner"` in HAR 2/3). Neither the Cashier UI/dashboard nor backend API permission enforcement has been executed or tested directly in this discovery phase.

---

## 1. Confirmed Role Hierarchy

| Role | Description | Confirmed Scope | Evidence Status |
|---|---|---|---|
| **Business Owner** | Primary merchant account holder (`"role": "business_owner"` in HAR 2/3). | Full access across all modules, multi-store management, cashier provisioning, billing, reports, and business settings. | `PRODUCTION NETWORK CONFIRMED` + `Client Confirmed` + `VIDEO DIRECTLY OBSERVED` |
| **Cashier / Employee** | Optional staff member created by Business Owner (`Cashiers` module). | Branch-scoped and governed by **23 per-cashier permission switches** plus **2 Business Settings financial visibility checkboxes**. Actual Cashier login & enforcement **`NOT VISIBLE`**. | `Client Confirmed` + `VIDEO DIRECTLY OBSERVED` (owner side) + `REQUIRES CLIENT CONFIRMATION` (cashier side) |
| **Public Verification User** | Consumers or inspection agents scanning a QR code or opening `ewarrant.co.tz/{hash}`. | Unauthenticated public service only. **Not** an authenticated mobile app role; no separate customer app required. | `Client Confirmed` + `PRODUCTION NETWORK CONFIRMED` (HAR 3 link) |

---

## 2. Cashier Granular Permissions Audit (All 23 Switches)

In both `Screenshot 2026-11-11 190853.png` and Video `02:02`–`02:36`, the `Cashiers` table renders **23 inline toggle switches** per cashier row.

### Legend
- **Visually Observed Default (Demo Cashier):** State seen on the single sample cashier row before editing (`ON` vs `OFF`).
- **Changed in Owner Video:** Whether the project owner toggled it during `Recording 2026-11-25 014140.mp4`.
- **Cashier UI Behavior:** How the Cashier mobile/web UI renders when `ON` vs `OFF` (`NOT VISIBLE` — never logged in as cashier).
- **Backend Enforcement:** Whether the production REST API rejects unauthorized calls (`UNKNOWN` — requires authorized cashier API testing / official docs).

| # | Observed UI Permission Label | Related Module | State Observed in Video (`02:02`) | Changed in Owner Video? | Expected Purpose (`INFERRED`) | Cashier UI & Actual Enforcement Status |
|:-:|:---|:---|:-:|:---|:---|:---|
| 1 | `Create Warrant` | M03 Warrants | **ON** | No | Allow issuing new warranties | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 2 | `View Warrants` | M03 Warrants | **ON** | No | Allow viewing warranty list/details | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 3 | `Export Warrants` | M03 Warrants | **ON** | No | Allow exporting/downloading warranties | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 4 | `Create Invoice` | M06 Invoices | **ON** | No | Allow creating Invoice/Receipt/Proforma | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 5 | `View Invoices` | M06 Invoices | **ON** | No | Allow viewing documents list | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 6 | `Export Invoices` | M06 Invoices | **ON** | No | Allow exporting/downloading documents | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 7 | `Send Marketing Sms` | M11 Bulk SMS | **OFF** | **YES** (`02:14` ON -> `02:18` OFF; 2 `Permission updated` toasts + logged in `Activity`) | Allow sending Bulk SMS campaigns | **Owner toggle verified** (`VIDEO DIRECTLY OBSERVED`); **Cashier UI & backend check `UNKNOWN`** |
| 8 | `Purchase Credits` | M13 Credits | **OFF** | No | Allow buying credits / packages | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 9 | `View Financial Reports` | M15 Reports | **OFF** | No | Allow viewing Reports analytics | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 10 | `View Products` | M08 / M05 Products | **OFF** | No | Allow viewing product catalog | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 11 | `View Stock` | M05 Stock Dashboard | **ON** | No | Allow viewing stock quantities | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 12 | `Manage Stock Products` | M05 Stock Dashboard | **OFF** | No | Allow editing/managing stock products | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 13 | `View Purchases` | M05 Stock Dashboard | **OFF** | No | Allow viewing stock purchases | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 14 | `Approve Pre Purchases` | M05 Stock Dashboard | **OFF** | No | Allow approving pre-purchase orders | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 15 | `View Sales` | M05 / M06 Sales | **OFF** | No | Allow viewing sales records | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 16 | `Create Sales` | M05 / M06 Sales | **OFF** | No | Allow recording Quick Sales / Sales | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 17 | `Create Returns` | M05 Stock Dashboard | **OFF** | No | Allow processing stock/sales returns | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 18 | `Manage Expenses` | M05 Stock Dashboard | **OFF** | No | Allow recording/editing expenses | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 19 | `View Activity Logs` | M16 Activity | **OFF** | No | Allow viewing business activity logs | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 20 | `View Sms Logs` | M11 SMS Logs | **OFF** | No | Allow viewing outbound SMS logs | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 21 | `Manage Sms Templates` | M11 SMS Templates | **OFF** | No | Allow editing SMS templates | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 22 | `Manage Warranty Terms` | M17 Terms | **OFF** | No | Allow editing Default Warrant Terms | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |
| 23 | `Manage Business Profile` | M17 Settings | **OFF** | No | Allow editing Business Settings/Profile | **`NOT VISIBLE` / `UNKNOWN` (Backend `REQUIRES CLIENT CONFIRMATION`)** |

---

## 3. Additional Business-Wide Cashier Visibility Controls (`Business Settings`)

Directly observed on `/pages/business/profile` (`06:26`):

1. **`Show buying price to cashiers and other users`** (unchecked by default): *"Hidden by default. Owners always see buying price."* (`VIDEO DIRECTLY OBSERVED`).
2. **`Show profit to cashiers and other users`** (unchecked by default): *"Hidden by default. Owners always see profit."* (`VIDEO DIRECTLY OBSERVED`).
3. **`Maximum Past Sale Days`** (default `3`, `-1` disables): Appears to bound backdated sales/documents (`INFERRED`, applies to cashiers/users — **`REQUIRES CLIENT CONFIRMATION`**).

---

## 4. Branch Scoping & Administrative Boundaries

| Capability | Business Owner | Cashier / Employee | Evidence & Unknowns |
|---|---|---|---|
| **Manage Stores (`Add Store`, `Merge Stores`)** | Full (`VIDEO DIRECTLY OBSERVED`) | No switch in 23-permission list (`INFERRED` Owner-only) | **`REQUIRES CLIENT CONFIRMATION`** |
| **Manage Cashiers (`+ Add Cashier`, toggle 23 switches)** | Full (`VIDEO DIRECTLY OBSERVED` for existing row toggles; `+ Add Cashier` creation modal **`NOT VISIBLE`**) | No switch in 23-permission list (`INFERRED` Owner-only) | **`REQUIRES CLIENT CONFIRMATION`** |
| **Store Context Scope** | Global (`All stores`) or any specific store | Assigned store(s) only: locked if 1 store, selectable subset if >1 store (`FRONTEND SOURCE REFERENCE`: `app.js` L164–263) | **Backend enforcement `UNKNOWN` / `REQUIRES CLIENT CONFIRMATION`** |
| **Customer Directory / Google Contacts / WhatsApp / Reviews / Support / Warrant Periods / Sender ID / Public Profile** | Full (subject to account entitlements) | No explicit toggle among the 23 switches for Customers, Google Contacts, Reviews, WhatsApp, Support, Periods, Sender ID, or Public Profile | **Cashier accessibility for non-toggled modules is `NOT VISIBLE` / `REQUIRES CLIENT CONFIRMATION`** |

---

## 5. Mandatory Distinction: Frontend Visibility vs. Backend Authorization

For the Flutter app:
- **Never treat UI route hiding or disabled switches as security.** The backend must enforce all 23 permission keys, `buying_price`/`profit` field redaction, store ID scoping, and entitlement checks on every API endpoint.
- The authentication/session contract must provide **exact machine-readable role identifiers, active permission keys (matching the 23 flags), assigned store list, and financial visibility flags**—either in the login response OR via a dedicated session/profile/context endpoint if supported by the backend (`REQUIRES CLIENT CONFIRMATION`).
