# Consolidated Technical Findings (Independent Live Audit)

## 1. Architecture & Technology Stack (`DIRECTLY OBSERVED` / `NETWORK CONFIRMED`)
- **Hosting & Transport:** `LiteSpeed` serving HTTP/2 over HTTPS with `strict-transport-security: max-age=31536000`, `x-frame-options: SAMEORIGIN`, `x-content-type-options: nosniff`, `referrer-policy: strict-origin-when-cross-origin`, and strict `content-security-policy`.
- **Frontend Stack:** Server-rendered PHP HTML templates using Bootstrap `5.3.3`, Bootstrap Icons `1.11.3`, custom `app.css` / `app.js` / DataTable JS, Quill `v1.3.7` (terms rich text), `html5-qrcode@2.3.8` (barcode/IMEI scanning), PWA (`/manifest.php` + `/service-worker.php`), and GA4 (`G-H25DBNPDBY`).
- **Session & AJAX Protocol:** Browser session cookie + `<meta name="csrf-token">` + `x-csrf-token` request header on `fetch` calls to `/api/*`.

---

## 2. Role & Permission Enforcement Findings (`NETWORK CONFIRMED`)
- **Separate Role Route Prefixes + Shared Routes:** Cashiers route to `/pages/cashier/dashboard`, `warrants`, `create-warrant`, `view-warrant`, `invoices`, `create-invoice`, `customers`, `profile`, while sharing `/pages/business/reviews`, `whatsapp`, `support` (all `200`).
- **Granular Backend Enforcement Works on Most Endpoints:** Tested blocked pages returned `403`, blocked APIs returned `403` with permission names (`send_marketing_sms`, `purchase_credits`, `view_financial_reports`, `view_products`), and `/edit-warrant` enforced a **30-day cashier edit lock** via `302` redirect (`edit_locked=1`).
- **Entitlement Paywalls (`HTTP 402`) Take Precedence:** `Stock Dashboard`, `Sales?quick_sale=1`, `Stock Receipts`, and `Public Profile` return `HTTP 402` even for a Cashier with `view_stock = 1`.
- **Identified Authorization & UI Defects:**
  1. `GET /api/warrants/list` exposes `estimated_profit_tzs`, `estimated_sms_cost_tzs`, `estimated_credit_revenue_tzs`, `warrant_unit_price_tzs`, and `main_wallet_avg_cost_tzs` to a Cashier lacking `view_financial_reports` and `show_profit_to_users`.
  2. `GET /api/stores/list` returns `200` to the Cashier even though `/pages/business/stores` returns `403`.
  3. Cashier mobile `.bottom-nav` displays a `Credits` link (`/pages/cashier/credits`) that yields `403 Access Denied`.
  4. `/api/notifications/state` returns `/pages/business/*` hrefs for inaccessible Cashier features, and Cashier sidebar renders an empty `BILLING` section header.

---

## 3. UI/UX & Mobile Translation Findings (`DIRECTLY OBSERVED`)
- **Branding Inconsistency:** Inline `<style>` overrides establish `#1E3675` (Navy) + `#F8D800` (Golden Yellow) + `Barlow`, whereas `assets/css/app.css` and `/manifest.php` still retain legacy `#267568` teal, and Bootstrap overrides body font to `system-ui` on portal pages.
- **Form Accessibility & Autofill Defects:** Multiple missing `<label for>` attributes and missing `autocomplete="new-password"` on `/register` (causing Chrome to autofill a saved phone number into `Region *`).
- **Blocking `#zeroCreditsModal`:** Reappears on Business Owner Dashboard page loads when warrant credits equal `0`—Flutter mobile UX should replace this with a non-blocking banner/chip.
- **Unauthenticated Public Verification:** Short links redirect to `/verify?id={uuid}` (`HTTP 200`), displaying full certificate details, QR/barcode PNGs, and customer PII without authentication; note there is no `/verify` entry point on the marketing landing page (`/`).
