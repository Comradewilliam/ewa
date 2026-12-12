# Authentication & Security Investigation (Live Website)

## 1. Web Authentication Mechanism (`DIRECTLY OBSERVED` / `NETWORK CONFIRMED`)
- **Login Entry:** `https://ewarrant.co.tz/login` renders `#loginForm` with `phone` (`type="tel"`, `autocomplete="tel"`) and `password` (`type="password"`, `autocomplete="current-password"`, eye toggle).
- **Login Submission (`DIRECTLY OBSERVED` in page script):** Calls `EW.ajax('/api/auth/login', ...)` sending `X-CSRF-TOKEN` header + `csrf_token` JSON field.
- **Session & CSRF Model (`NETWORK CONFIRMED`):**
  - Authenticated requests rely on server-managed session cookies (`HttpOnly` / browser cookie jar—not exposed in JS) paired with `<meta name="csrf-token">` in HTML pages and `x-csrf-token` request headers on `/api/*` `fetch` calls.
  - Registration (`/register` → `/api/auth/register`) and password reset (`/forgot-password` → `/api/auth/request-password-reset`) follow the same AJAX+CSRF pattern (`REQUIRES AUTHORIZATION` to submit).
  - Logout links in both Owner and Cashier sidebars point to `/api/auth/logout`.

## 2. Role Routing & Identity Confirmation (`DIRECTLY OBSERVED` / `NETWORK CONFIRMED`)
- **Business Owner:** Redirects to `/pages/business/dashboard`; sidebar footer shows `Business owner`; `GET /api/notifications/state` returns `"role": "business_owner"`.
- **Cashier:** Redirects to `/pages/cashier/dashboard`; sidebar footer shows `Cashier`; `GET /api/notifications/state` returns `"role": "cashier"`.
- **Impersonation Feature (`UI OBSERVED`):** Business Owner `Cashiers` table includes a `Login as cashier` row action (`REQUIRES AUTHORIZATION` — not executed).

## 3. HTTP Security Headers (`NETWORK CONFIRMED`)
Observed on document responses (`/` and portal pages):
- `strict-transport-security: max-age=31536000`
- `x-frame-options: SAMEORIGIN`
- `x-content-type-options: nosniff`
- `referrer-policy: strict-origin-when-cross-origin`
- `permissions-policy: camera=(self), microphone=(), geolocation=(), usb=()`
- `content-security-policy`: restricts `default-src 'self'`, `object-src 'none'`, `frame-ancestors 'self'`; permits `'unsafe-inline'` scripts/styles plus `cdn.jsdelivr.net`, `cdn.quilljs.com`, `unpkg.com`, `fonts.googleapis.com`, `www.googletagmanager.com`.

## 4. Security Observations (`NETWORK CONFIRMED` / `DIRECTLY OBSERVED`)
1. **Authorization Leaks on Cashier Role:**
   - `GET /api/warrants/list` includes `estimated_credit_revenue_tzs`, `estimated_sms_cost_tzs`, `estimated_profit_tzs`, `warrant_unit_price_tzs`, and `main_wallet_avg_cost_tzs` even when `view_financial_reports = 0` and `show_profit_to_users = 0`.
   - `GET /api/stores/list` returns `200` to the Cashier despite `/pages/business/stores` returning `403`.
2. **Unauthenticated Public Exposure on `/verify?id={uuid}`:**
   - Public verification renders full customer name, customer phone, serial/IMEI, and product price without authentication.
3. **Browser Autofill Side Effect on `/register`:**
   - Missing `autocomplete="new-password"` on `#registerForm` caused Chrome password autofill to prefill a saved login phone number into the `Region *` combobox above `Password`.
4. **CSP `'unsafe-inline'`:** Inline scripts and inline styles remain enabled on web pages (no impact on native Flutter REST client, relevant to web security posture).
