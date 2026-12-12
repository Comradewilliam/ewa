# Network & Endpoint Inventory (Live Website Audit)

Every request below was directly observed in Chrome DevTools (`list_network_requests` / `get_network_request`) during live read-only navigation of `https://ewarrant.co.tz/`. All tokens, cookies, CSRF values, and personal data are redacted.

---

## 1. Request Category Distinction (`NETWORK CONFIRMED`)

1. **Normal Page Navigation (`document`, HTML):** `/`, `/login`, `/register`, `/forgot-password`, `/verify?id=...`, `/pages/business/*`, `/pages/cashier/*`.
2. **HTML Form / GET Navigation:** Dashboard & Reports date filter (`GET /pages/business/dashboard?date_filter=...&date_from=...&date_to=...`).
3. **AJAX / Fetch JSON & Binary Endpoints (`/api/*`):** Sent with session cookie + `x-csrf-token: [REDACTED_TOKEN]` header.
4. **Inline Client-Side AJAX References (Unexecuted Read-Only):** `/api/auth/login`, `/api/auth/register`, `/api/auth/request-password-reset`, `/api/auth/logout`, `/api/google/connect?mode=import`, `/api/warrants/export-pdf`, `/api/warrants/export-png`.
5. **Third-Party Service Requests:** `cdn.jsdelivr.net` (Bootstrap 5.3.3, Bootstrap Icons 1.11.3, `html5-qrcode@2.3.8`), `cdn.quilljs.com` (Quill 1.3.7), `fonts.googleapis.com` / `fonts.gstatic.com` (`Barlow`), `www.googletagmanager.com` / `www.google-analytics.com` (GA4 `G-H25DBNPDBY`).

---

## 2. Observed `/api/*` Endpoints (`NETWORK CONFIRMED`)

| URL (Sanitized) | Method | Req Type | Query / Param Names | Owner Status | Cashier Status | Resp Type & Sanitized Structure | Auth / CSRF | Module |
|---|---|---|---|:-:|:--:|:---|---|---|
| `/api/notifications/state` | `GET` | Fetch | None | `200` | `200` | JSON: `{ success, role, notifications: { support, sender_id, actions, stock_receiving, total_unread } }` | Cookie + `x-csrf-token` | Global Polling |
| `/api/warrants/list` | `GET` | Fetch | `page`, `per_page`, `search`, `created_from`, `created_to` | `200` | `200` | JSON: `{ success, data: [warrant rows incl. financial est fields], stats, total, page, per_page, total_pages }` | Cookie + `x-csrf-token` | Warrants |
| `/api/warrants/qr` | `GET` | Image | `uuid` | `200` | `200` | `image/png` QR code | Cookie | View Warrant |
| `/api/warrants/resend-log` | `GET` | Fetch | `uuid` | `200` | `200` | JSON: `{ success, data: [] }` | Cookie + `x-csrf-token` | View Warrant |
| `/api/invoices/list` | `GET` | Fetch | `page`, `per_page`, `search` | `200` | `200` | JSON: `{ success, data: [], ... }` | Cookie + `x-csrf-token` | Invoices |
| `/api/customers/list` | `GET` | Fetch | `page`, `per_page`, `search` | `200` | `200` | JSON: `{ success, data: [customer rows], ... }` | Cookie + `x-csrf-token` | Customers |
| `/api/customers/get` | `GET` | Fetch | `id` | `200` | `200` | JSON: `{ success, data: {customer} }` | Cookie + `x-csrf-token` | Customers |
| `/api/customers/warrants` | `GET` | Fetch | `customer_id`, `per_page` | `200` | `200` | JSON: `{ success, data: [warrants] }` | Cookie + `x-csrf-token` | Customers |
| `/api/google/status` | `GET` | Fetch | None | `200` | `403` | JSON: `{ configured, connected, account_status, sync_feature_enabled, has_write_scope, redirect_uri }` (Cashier: `"Access denied"`) | Cookie + `x-csrf-token` | Google Contacts |
| `/api/reviews/list` | `GET` | Fetch | *(default)* | `200` | `200` | JSON: `{ success, data: [], summary: {} }` | Cookie + `x-csrf-token` | Reviews |
| `/api/cashiers/list` | `GET` | Fetch | `page`, `per_page`, `search` | `200` | `403` | JSON: `{ success, data: [cashier + 23 flags] }` (Cashier: `"Access denied"`) | Cookie + `x-csrf-token` | Cashiers |
| `/api/sms/customers` | `GET` | Fetch | `page`, `per_page`, `source`, `q` | `200` | `403` | JSON: recipient list (Cashier: `"Permission denied: send_marketing_sms"`) | Cookie + `x-csrf-token` | Bulk SMS |
| `/api/sms/campaigns/list` | `GET` | Fetch | `per_page` | `200` | `403` | JSON: campaigns list (Cashier: `"Permission denied: send_marketing_sms"`) | Cookie + `x-csrf-token` | Bulk SMS |
| `/api/sms/logs` | `GET` | Fetch | `page`, `per_page`, `search`, `purpose` | `200` | `403` | JSON: `{ success, data: [sms rows] }` (Cashier: `"Access denied"`) | Cookie + `x-csrf-token` | Bulk SMS / SMS Logs |
| `/api/whatsapp/replies` | `GET` | Fetch | `page`, `per_page`, `search`, `sort`, `direction` | `200` | `200` | JSON: `{ success, data: [], stats: { total, today, last_7d } }` | Cookie + `x-csrf-token` | WhatsApp |
| `/api/support/messages` | `GET` | Fetch | None | `200` | `200` | JSON: `{ success, messages: [...], unread_total }` | Cookie + `x-csrf-token` | Support |
| `/api/credits/transactions` | `GET` | Fetch | `page`, `per_page`, `search` | `200` | `403` | JSON: `{ success, data: [...], total, summary: { total_in, total_out, net_delta } }` (Cashier: `"Permission denied: purchase_credits"`) | Cookie + `x-csrf-token` | Credits |
| `/api/reports/business-analytics` | `GET` | Fetch | `date_from`, `date_to` | `200` | `403` | JSON: analytics widgets data (Cashier: `"Permission denied: view_financial_reports"`) | Cookie + `x-csrf-token` | Reports |
| `/api/reports/custom` | `GET` | Fetch | `date_from`, `date_to`, `report` | `200` | `403` | JSON: detail report rows (Cashier: `"Permission denied: view_financial_reports"`) | Cookie + `x-csrf-token` | Reports |
| `/api/stores/list` | `GET` | Fetch | `include_inactive` | `200` | `200` | JSON: `{ success: true, data: [] }` *(Note: 200 for Cashier despite 403 HTML page!)* | Cookie + `x-csrf-token` | Stores |
| `/api/products/list` | `GET` | Fetch | `page`, `per_page`, `search` | `200` | `403` | JSON: `{ success, data: [product rows] }` (Cashier: `"Permission denied: view_products"`) | Cookie + `x-csrf-token` | Warrant Products |
| `/api/sms/templates/list` | `GET` | Fetch | None | `200` | `403` | JSON: 4 templates (Cashier: `"Access denied"`) | Cookie + `x-csrf-token` | SMS Templates |
| `/api/sender-id/my-requests` | `GET` | Fetch | None | `200` | `403` | JSON: sender ID requests (Cashier: `"Access denied"`) | Cookie + `x-csrf-token` | Sender ID |
| `/manifest.php` | `GET` | Manifest | None | `200` | `200` | `application/manifest+json` (PWA manifest) | Public | PWA |
| `/{short_code}` → `/verify?id={uuid}` | `GET` | Document | `id` (`uuid`) | `302/200` | `302/200` | HTML certificate view (`Verify Warranty - e-Warrant`) | Public (Unauth) | Public Verify |

---

## 3. Observed Page Routes Status Comparison (`Owner` vs `Cashier`)

- **Owner `402` Entitlement Gates (`NETWORK CONFIRMED`):** `/pages/business/stock-dashboard`, `/pages/business/sales?quick_sale=1`, `/pages/business/stock-receipts`, `/pages/business/public-profile`.
- **Cashier `302` Redirect (`NETWORK CONFIRMED`):** `/pages/cashier/edit-warrant?uuid=...` and `/pages/business/edit-warrant?uuid=...` → `/pages/cashier/view-warrant?uuid=...&edit_locked=1`.
- **Cashier `403` Blocks (`NETWORK CONFIRMED`):** `/pages/cashier/credits`, `/pages/business/credits`, `/subscriptions`, `/sms`, `/reports`, `/activity`, `/stores`, `/cashiers`, `/public-profile`, `/sender-id`, `/google-contacts`, `/terms`, `/warrant-periods`, `/sms-templates`, `/sms-logs`, `/products`, `/sales?quick_sale=1`, `/pages/business/dashboard`, `/pages/business/warrants`, `/pages/business/customers`.
