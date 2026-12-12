# Cashier Investigation Report

**Role Verified:** `Cashier` in sidebar footer (`[REDACTED_CASHIER_NAME]`) and `"role": "cashier"` in `GET /api/notifications/state` (`NETWORK CONFIRMED`).  
**Assigned Store State:** `store_ids: []` (unassigned / single-location business with 0 stores).  
**Observed Permission Set (from Owner Cashiers table):** `create_warrant=1`, `view_warrants=1`, `export_warrants=1`, `create_invoice=1`, `view_invoices=1`, `export_invoices=1`, `view_stock=1`; all remaining 16 permissions = `0`.

---

## 1. Cashier Login & Dashboard Layout (`DIRECTLY OBSERVED`)
- **Login Entry:** Uses the same `/login` page; upon authentication as Cashier, redirects to `/pages/cashier/dashboard` (`Cashier Dashboard - e-Warrant`).
- **Dashboard Differences vs. Business Owner:**
  - Shows only **2 KPI cards** (`1 Warrants`, `0 Today`) and **2 Quick Actions** (`New Warrant`, `View Warrants`).
  - Omits date filter bar, Stock promo banner, `#zeroCreditsModal`, credit balance cards, `Financial Summary`, `Quick Sale`, and `Business Info`.
  - Topbar contains no store switcher.
- **Sidebar Structure:**
  - `OVERVIEW`: `Dashboard` (`/pages/cashier/dashboard`)
  - `OPERATIONS`: `Warrants` (`/pages/cashier/warrants`), `Stock Dashboard` (`/pages/business/stock-dashboard`), `Invoices` (`/pages/cashier/invoices`), `Customers` (`/pages/cashier/customers`), `Reviews` (`/pages/business/reviews`), `WhatsApp` (`/pages/business/whatsapp`), `Support` (`/pages/business/support`)
  - `BILLING`: Section header rendered with **0 links**.
  - `SETTINGS`: `Business Settings` (`/pages/cashier/profile`)
- **Bottom Mobile Navigation (`.bottom-nav`) Bug (`UI OBSERVED` / `NETWORK CONFIRMED`):**  
  Renders `Dashboard | Warrants | Invoices | Stock | Credits | Settings`, where `Credits` links to `/pages/cashier/credits`—which returns **HTTP 403 Access Denied** for this Cashier (`purchase_credits = 0`).

---

## 2. Accessible vs. Restricted Modules (`DIRECTLY OBSERVED` / `NETWORK CONFIRMED`)

| Area | Cashier Access Observed | UI & Backend Behavior |
|---|---|---|
| **Warrants** | Accessible (`/pages/cashier/warrants`, `create-warrant`, `view-warrant`) | List hides `Import`, `Quick Sale`, Date filters, 5 KPIs, `USER NOTES`, `LINK OPENS`, `Edit`, `PNG`, `Add to Sales`, and `Delete` (leaving `View` & `PDF`). View page hides `Edit`/`Delete` but shows `Download PDF`/`PNG`, `Copy Link`, `Resend SMS`/`WhatsApp`. Direct GET to `/edit-warrant` returns **302** to `view-warrant?edit_locked=1` (`"Cashiers cannot edit warrants older than 30 days."`). |
| **Invoices** | Accessible (`/pages/cashier/invoices`, `create-invoice`) | Identical table/filters to Owner; `create-invoice` disabled when business has 0 credits. |
| **Quick Sale** | **Blocked (`403`)** | `/pages/business/sales?quick_sale=1` returns `403 Access Denied`. |
| **Customers** | Accessible (`/pages/cashier/customers`) | Hides `Import`, `+ Add customer`, `NOTES` column, and `Edit`; retains `Export selected`, `Export all`, and `View` modal. |
| **Stock / Receipts** | **Paywall (`402`)** | `/pages/business/stock-dashboard` and `/stock-receipts` return `402 Subscription Required` before Cashier permission checks. |
| **Warrant Products** | **Blocked (`403`)** | `/pages/business/products` and `GET /api/products/list` return `403` (`"Permission denied: view_products"`). |
| **Reviews / WhatsApp / Support** | Accessible (`200`) | All three load `/pages/business/*` views and `200` JSON APIs (`reviews/list`, `whatsapp/replies`, `support/messages`). |
| **Business Settings** | Read-Only (`200`) | `/pages/cashier/profile` and `/pages/business/profile` render with all inputs/buttons `disabled` and notice requiring `"Edit business profile & logo"`. Owner-only flags (`warrant_products_menu_visible`, `show_buying_price_to_users`, `show_profit_to_users`) are omitted. |
| **Reports / Activity / Billing / Staff / Stores / SMS / Terms / Periods / Google Contacts / Public Profile** | **Blocked (`403`)** | HTML pages return `403 Access Denied`. |

---

## 3. Frontend Hiding vs. Backend Authorization Findings (`NETWORK CONFIRMED`)

1. **Financial Data Exposure in `GET /api/warrants/list`:**  
   Despite `view_financial_reports = 0` and `show_profit_to_users = 0`, `GET /api/warrants/list` (`200`) returns `estimated_credit_revenue_tzs`, `estimated_sms_cost_tzs`, `estimated_profit_tzs`, `warrant_unit_price_tzs`, and `main_wallet_avg_cost_tzs` in row objects and `stats{}` to the Cashier session.
2. **`GET /api/stores/list` Returns `200` Despite `403` Page Block:**  
   `/pages/business/stores` returns `403`, whereas `GET /api/stores/list?include_inactive=1` returns `200` (`{"success":true,"data":[]}`).
3. **Notification State Hrefs Ignore Cashier Role:**  
   `GET /api/notifications/state` returns `/pages/business/sender-id`, `/pages/business/activity`, and `/pages/business/stock-dashboard` hrefs even when the Cashier lacks access (`403` / `402`).
4. **Confirmed `403` API Enforcement on Other Blocked APIs:**  
   Backend explicitly returned `403` with permission messages (`"Permission denied: send_marketing_sms"`, `"Permission denied: purchase_credits"`, `"Permission denied: view_financial_reports"`, `"Permission denied: view_products"`) or `"Access denied"` (`/api/google/status`, `/api/cashiers/list`, `/api/sms/logs`, `/api/sms/templates/list`, `/api/sender-id/my-requests`).
