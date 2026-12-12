# Discovered Modules Inventory (Live Website Observation)

All modules below were discovered directly by navigating `https://ewarrant.co.tz/` during the live Business Owner, Cashier, and Public inspections.

## 1. Public / Unauthenticated Modules

| # | Module | Exact URL(s) | Purpose | Evidence Class |
|:-:|:---|:---|:---|:---|
| P1 | **Public Marketing Landing Page** | `/` | Product marketing, capabilities overview, merchant testimonials, PWA install prompt, Login/Register CTAs *(no public verify form present)* | `DIRECTLY OBSERVED` |
| P2 | **Authentication & Recovery** | `/login`, `/register`, `/forgot-password` | Phone+password login, Business Owner registration, phone password reset request | `DIRECTLY OBSERVED` |
| P3 | **Public Warranty Verification** | `/{short_code}` → `/verify?id={uuid}` | Unauthenticated digital warranty card showing product, serial/IMEI barcode, customer info, QR code, and terms | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
| P4 | **Legal Pages** | `/privacy-policy.html`, `/terms-of-service.html` | Privacy policy (incl. Google API Limited Use & Meta data deletion) and Terms of Service | `DIRECTLY OBSERVED` |

---

## 2. Authenticated Business Owner Modules

| # | Sidebar Group | Module Name | Exact URL(s) | Owner Status | Cashier Test Account Status | Evidence Class |
|:-:|:---|:---|:---|:---|:---|:---|
| 1 | `OVERVIEW` | **Dashboard** | `/pages/business/dashboard` (Cashier: `/pages/cashier/dashboard`) | Full KPIs, date filters, Financial Summary, Quick Actions, Business Info | 2 KPI cards + 2 Quick Actions only | `DIRECTLY OBSERVED` |
| 2 | `OPERATIONS` | **Warrants** | `/pages/business/warrants`, `create-warrant`, `view-warrant`, `edit-warrant` (and `/pages/cashier/*`) | Full CRUD + Import + Export PDF/PNG + Add to Sales + Resend | List/View/Create + Export PDF/PNG; Edit locked >30d (`302`); Delete hidden | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
| 3 | `OPERATIONS` | **Stock Dashboard** (`New`) | `/pages/business/stock-dashboard` | `HTTP 402` Entitlement Gate (`Unlock Stock Dashboard for free`) | `HTTP 402` Entitlement Gate (checked before Cashier perms) | `NETWORK CONFIRMED` |
| 4 | `OPERATIONS` | **Quick Sale & Stock Receipts** | `/pages/business/sales?quick_sale=1`, `/pages/business/stock-receipts` | `HTTP 402` Entitlement Gate | `sales`: `HTTP 403`; `stock-receipts`: `HTTP 402` | `NETWORK CONFIRMED` |
| 5 | `OPERATIONS` | **Invoices** | `/pages/business/invoices`, `create-invoice` (and `/pages/cashier/*`) | List + filters + KPIs; `create-invoice` disabled when 0 credits | Accessible (`200`), credit-gated when 0 credits | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
| 6 | `OPERATIONS` | **Customers** | `/pages/business/customers` (Cashier: `/pages/cashier/customers`) | Full list, view, add, edit, import, export | List, View, Export only (`Add`/`Edit`/`Import`/`Notes` hidden) | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
| 7 | `OPERATIONS` | **Google Contacts** (`Import`) | `/pages/business/google-contacts` | OAuth connection status, duplicate policy, import controls | `HTTP 403` (`Access Denied`) | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
| 8 | `OPERATIONS` | **Reviews** | `/pages/business/reviews` | 4 rating KPIs + review list (`0` rows) | Accessible (`200`), `GET /api/reviews/list` `200` | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
| 9 | `OPERATIONS` | **Cashiers** | `/pages/business/cashiers` | Cashier table, 23 inline permission switches, Add/Edit/Impersonate | `HTTP 403` (`Access Denied`) | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
| 10 | `OPERATIONS` | **Bulk SMS** | `/pages/business/sms` | 4 tabs: Compose & Send, Campaigns, Message Logs, Buy SMS Credits | `HTTP 403` (`Access Denied`) | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
| 11 | `OPERATIONS` | **WhatsApp** | `/pages/business/whatsapp` | Balance, `en / ewarrantenglish`, `100 TZS`, Customer Replies table | Accessible (`200`), `GET /api/whatsapp/replies` `200` | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
| 12 | `OPERATIONS` | **Support** | `/pages/business/support` | Two-pane live/polled chat history & composer | Accessible (`200`), `GET /api/support/messages` `200` | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
| 13 | `OPERATIONS` | **Public Profile** (`Premium`) | `/pages/business/public-profile` | `HTTP 402` Entitlement Gate (`Subscription required`) | `HTTP 403` (`Access Denied`) | `NETWORK CONFIRMED` |
| 14 | `BILLING` | **Credits** | `/pages/business/credits` (Cashier: `/pages/cashier/credits`) | Balances, Warrant/WhatsApp Selcom forms, Credit History table | `HTTP 403` (`Access Denied` despite bottom-nav link) | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
| 15 | `BILLING` | **Credit Packages** | `/pages/business/subscriptions` | 1 / 6 / 12-month Selcom packages (`19,000` / `90,000` / `144,000 TZS`) | `HTTP 403` (`Access Denied`) | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
| 16 | `BILLING` | **Reports** | `/pages/business/reports` | Date-filtered Warrant Detail Report, Export CSV, 7 analytics sections | `HTTP 403` (`Access Denied`) | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
| 17 | `BILLING` | **Activity** | `/pages/business/activity` | `Special Notifications` / `Activity Logs` audit table (33 entries) | `HTTP 403` (`Access Denied`) | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
| 18 | `SETTINGS` | **Stores** | `/pages/business/stores` | Store list (`0` rows), Add Store modal, Merge Stores modal | Page `HTTP 403`; `GET /api/stores/list` returns `200` | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
| 19 | `SETTINGS` | **Business Settings** | `/pages/business/profile` (Cashier: `/pages/cashier/profile`) | Editable form, notification/visibility flags, Business Logo upload | `200` Read-only (`disabled` inputs + manager permission notice) | `DIRECTLY OBSERVED` |
| 20 | `SETTINGS` | **Warrant Terms** | `/pages/business/terms` | Quill v1.3.7 rich-text editor for default Swahili warranty clauses | `HTTP 403` (`Access Denied`) | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
| 21 | `SETTINGS` | **Warrant Periods** | `/pages/business/warrant-periods` | 6 active durations + Preset & Custom duration builders | `HTTP 403` (`Access Denied`) | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
| 22 | `SETTINGS` | **SMS Templates** | `/pages/business/sms-templates` | 4 templates (Warrant/Invoice × Customer/Owner) with `{{variable}}` chips | `HTTP 403` (`Access Denied`) | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
| 23 | `SETTINGS` | **Sender ID** | `/pages/business/sender-id` | Locked until Warrant/SMS package purchased; 11-char request form | `HTTP 403` (`Access Denied`) | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
| 24 | `SETTINGS` | **SMS Logs** | `/pages/business/sms-logs` | Paginated outbound SMS delivery table (`2` historical rows) | `HTTP 403` (`Access Denied`) | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
| 25 | *(Conditional)* | **Warrant Products** | `/pages/business/products` | Linked from Dashboard `Business Info` (hidden from sidebar by default) | `HTTP 403` (`Access Denied`) | `DIRECTLY OBSERVED` / `NETWORK CONFIRMED` |
