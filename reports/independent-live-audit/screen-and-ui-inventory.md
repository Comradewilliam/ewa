# Screen, UI & Design Inventory (Live Website Observation)

## 1. Visual Design System Observed (`DIRECTLY OBSERVED`)

| Token / Property | Live Computed Value | Notes |
|---|---|---|
| **Primary Brand Color** | `--primary: #1E3675` (`rgb(30, 54, 117)`), dark `#001857`, light `#3c5493` | Inline `<style>` overrides `assets/css/app.css` legacy `#267568` teal default (`manifest.php` still serves `#267568`). |
| **Secondary Brand Color** | `--secondary: #F8D800` (`rgb(248, 216, 0)`), dark `#dfbf00`, light `#fff61e` | Used for active sidebar pill, secondary badges, and primary landing CTAs. |
| **Semantic Colors** | `--success: #28a745`, `--danger: #dc3545`, `--warning: #ffc107`, `--info: #17a2b8` | Paired with soft tinted alert cards (`#f0f2f5` body background, `#ffffff` cards). |
| **Typography** | `Barlow` (Google Fonts 100–900) | Headings (`H1`–`H4`) render in `Barlow`; `/login` & portal `body` fall back to Bootstrap `--bs-body-font-family` (`system-ui`) due to CSS specificity. |
| **Border Radii** | `--radius: 12px`, `--radius-sm: 8px` | Applied across cards, DataTable bars, and buttons. |

---

## 2. Layout & Responsive Behavior (`DIRECTLY OBSERVED`)

- **Desktop Portal (`1920x794`):** Fixed left `260px` navy gradient sidebar (`#001857` -> `#1E3675` -> `#001857`), collapsible via `#sidebarToggle`, paired with a scrollable main content canvas containing page header card, KPI cards, filter card, and DataTable card.
- **Mobile Web Shell:** Collapses sidebar behind `#sidebarToggleMobile` hamburger in `.app-topbar` and renders a persistent `.bottom-nav` bar (`Dashboard`, `Warrants`, `Invoices`, `Stock`, `Credits`, `Settings`) plus floating `Install App` PWA button.
- **DataTables Pattern:** Custom JS table wrapper (`Search...`, `Sort by` select, direction toggle, `Columns` visibility menu, page size `10`/`20`, pagination).
- **Rich Text & Scanning:** `Quill v1.3.7` for `terms_html`; `html5-qrcode@2.3.8` for barcode/IMEI scanning on Create/Edit Warrant.

---

## 3. Sanitized Screenshot Evidence Index (`evidence/`)

All screenshots below were captured from the live site and verified sanitized (user names, initials, business names, customer details, and phone numbers masked with `[REDACTED]`):

| # | Evidence File | Route / Context | Key Elements Captured |
|:-:|:---|:---|:---|
| 1 | [01-public-landing.png](./evidence/01-public-landing.png) | `/` (Public) | Hero, Capabilities, Operations Suite, WhatsApp API, Proof strip, Trusted logos, How it works, Reviews, Footer |
| 2 | [02-login-page.png](./evidence/02-login-page.png) | `/login` (Unauthenticated) | Branded card, Phone + Password w/ eye toggle, Login button, Forgot password & Register links |
| 3 | [03-owner-dashboard.png](./evidence/03-owner-dashboard.png) | `/pages/business/dashboard` | 23-item Owner sidebar, Stock promo banner, date filter pills, WhatsApp warning |
| 4 | [04-owner-warrants.png](./evidence/04-owner-warrants.png) | `/pages/business/warrants` | `All Time` filter, 5 KPI cards (`Public Link Opens`, `Recorded Sales`), Import / Quick Sale / New Warrant |
| 5 | [05-owner-create-warrant.png](./evidence/05-owner-create-warrant.png) | `/pages/business/create-warrant` | Customer type toggle, phone/name autocomplete, region, gender, note |
| 6 | [06-owner-stock-402-gate.png](./evidence/06-owner-stock-402-gate.png) | `/pages/business/stock-dashboard` | HTTP `402` lock screen (`Unlock Stock Dashboard for free`, Swahili copy, `Buy Credits`) |
| 7 | [07-owner-invoices.png](./evidence/07-owner-invoices.png) | `/pages/business/invoices` | 4 KPIs, Document type & status dropdowns, 8-column table |
| 8 | [08-owner-cashiers.png](./evidence/08-owner-cashiers.png) | `/pages/business/cashiers` | 23 inline permission toggle switches + impersonate/edit row actions |
| 9 | [09-owner-credits.png](./evidence/09-owner-credits.png) | `/pages/business/credits` | 3 balance cards + Selcom Warrant/WhatsApp top-up cards |
| 10 | [10-owner-credit-packages.png](./evidence/10-owner-credit-packages.png) | `/pages/business/subscriptions` | `1`, `6 (Popular)`, and `12` month packages (`19,000` / `90,000` / `144,000 TZS`) |
| 11 | [11-owner-reports.png](./evidence/11-owner-reports.png) | `/pages/business/reports` | Date range, `Export CSV`, 6 summary counters |
| 12 | [12-cashier-dashboard.png](./evidence/12-cashier-dashboard.png) | `/pages/cashier/dashboard` | Scoped Cashier sidebar, 2 KPIs, 2 Quick Actions |
| 13 | [13-cashier-warrants.png](./evidence/13-cashier-warrants.png) | `/pages/cashier/warrants` | Reduced Cashier columns (no `USER NOTES` / `LINK OPENS`), View & PDF actions only |
| 14 | [14-cashier-403-access-denied.png](./evidence/14-cashier-403-access-denied.png) | `/pages/cashier/credits` | HTTP `403` `"Access Denied — You do not have the required permission."` |

---

## 4. Mobile-First Flutter Translation Principles (`INFERRED`)

- **Do not copy the 23-item desktop sidebar or multi-column DataTables 1:1.**
- Convert 13-column tables (`Warrants`, `SMS Logs`) and dense 23-toggle table cells (`Cashiers`) into searchable card lists and grouped permission sheets.
- Replace blocking startup modals (`#zeroCreditsModal`) with non-blocking status chips/banners so date filtering and read-only browsing are uninterrupted.
- Honor role-scoped visibility (`Cashier` vs `Business Owner`) while relying on backend enforcement rather than UI hiding alone.
