# Client Technical Questions (Post-API Documentation Audit)

These questions reconcile the official `eWarrant Mobile API v1.0.0` OpenAPI specification (`https://ewarrant.co.tz/api/v1/openapi`) with remaining integration blockers for the Flutter Android application.

---

## 1. Authentication, Tokens & Hybrid Web Handoff (`P0`)

1. **Refresh Token Lifetime & Revocation:** Access tokens expire after 15 minutes, and refresh tokens rotate on every refresh. What is the **refresh token TTL** (e.g., 7 days, 30 days), and what exact `error.code` is returned when a refresh token is expired, revoked, or reused?
2. **Access Token Format:** Is `access_token` an opaque token or a JWT? (Architecture currently assumes opaque—please confirm.)
3. **Registration & Forgot Password:** `POST /auth/login` is in `/api/v1`, but Business Owner registration and Forgot Password are not. Should the Flutter app link users to `https://ewarrant.co.tz/register` and `https://ewarrant.co.tz/forgot-password` in a Custom Tab/WebView, or will `/api/v1` endpoints be added?
4. **Web Handoff (`POST /auth/web-session`) Contract:**
   - What exact JSON fields are returned inside `data` (e.g., `url`, `expires_at`)?
   - Does the handoff URL authenticate an external browser/Chrome Custom Tab seamlessly without re-prompting for login, and does it respect `store_id`?
   - Can Cashiers use `POST /auth/web-session` for modules they have permission to access?
5. **`X-App-Variant` Header:** `LoginRequest` exposes `X-App-Variant` (`ewarrant` | `sasiws`). Should the eWarrant Android app always send `X-App-Variant: ewarrant`?

---

## 2. Context, Roles, Permissions & Error Codes (`P0`)

6. **`Context.user`, `Context.business`, and `Context.permissions[]` Schemas:** Please provide sample JSON payloads (or OpenAPI schema definitions) for `POST /auth/login` and `GET /context` showing exact field names for:
   - User ID, name, phone, and role (`business_owner` vs `cashier`).
   - Business ID, name, settings flags (e.g., `show_warrant_products`, `show_buying_price`, `show_profit`, `max_past_sale_days`), and entitlements.
   - All exact strings returned in `permissions[]` and how they map to the 23 Cashier permissions.
7. **`403 Forbidden` Error Codes:** Does the backend return distinct `error.code` values to separate **Cashier permission denial**, **expired subscription / locked Stock Dashboard**, and **unauthorized `store_id` scope**? Please provide the complete `error.code` list.

---

## 3. Undocumented Payloads, Filters & Single-Location Edge Cases (`P0`)

8. **Sample Responses for Untyped Endpoints:** Please provide sample JSON `data` payloads for:
   - `GET /warrants/form-options`
   - `GET /subscriptions/status`
   - `GET /reports/warrants`
   - `POST /warrants`, `POST /sales`, `POST /stock/receipts`, `POST /invoices` (e.g., created ID, `verify_url`, updated credit balance)
   - Each `ListData.items` type (`warrants`, `customers`, `customer-suggestions`, `product-suggestions`, `stock/products`, `sales`, `invoices`, `purchases`, `returns`, `notifications`, `sms/campaigns`, `support/conversations`, `finance/entries`).
9. **Single-Location Merchants (`store_id >= 1` vs `null`):** `StockReceiptCreateRequest` and `InvoiceCreateRequest` require `store_id: integer (>= 1)`. If a business has created zero branches (`stores: []`, `active_store_id: null`), what `store_id` should Flutter send—is there a default primary store ID returned in `stores[]` or `context`, or is creating a store required first?
10. **Store Context Precedence:** Both `PUT /context/store` (device active store) and per-request `store_id` parameters exist. If `store_id` is omitted on `GET /warrants` or `GET /dashboard`, does the backend automatically scope to the device's `active_store_id` from `PUT /context/store`?
11. **Dashboard & Reports Date Filtering:** `GET /dashboard` and `GET /reports/warrants` do not document `date_filter` / `date_from` / `date_to` parameters. Are date filters supported undocumented, or planned, or only available in the web portal (`web-session`)?

---

## 4. Public Verification, Stock Model, Push & Billing (`P1` / Policy)

12. **Public Warranty Verification (`/{hash}`):** Since `/api/v1` has no public verification or public review endpoint, should the Android app open `https://ewarrant.co.tz/{code}` (after QR scan or manual entry) in an in-app Custom Tab/WebView, or is a public JSON verification endpoint planned?
13. **Stock Entitlement Model (`stock_access_model`):** `Dashboard` exposes `trial_active`, `stock_subscription_active`, `stock_dashboard_access`, and `stock_access_model`, whereas the website locked screen states `"Unlock Stock Dashboard for free"` / one-time credit purchase. Please confirm the authoritative backend rule governing `stock_dashboard_access`.
14. **Push Notifications (`POST /devices/push-token`):** Should MVP integrate Firebase Cloud Messaging (FCM) to obtain device tokens for `POST /devices/push-token`, and is there an endpoint to mark notifications as read?
15. **Billing, Distribution Channel & Google Play Policy:** Because `/api/v1` does not include native Selcom checkout endpoints (and lists `credits`/`subscriptions` under `web-session`), please confirm:
    - Intended Android distribution channel (Google Play Store vs. direct APK).
    - Whether the Android app should be **consumption-only** (directing merchants to the website outside the app or via policy-compliant flows) or must support in-app credit/subscription purchases.
    - Compliance with Google Play Payments policy ([9858738](https://support.google.com/googleplay/android-developer/answer/9858738), [10281818](https://support.google.com/googleplay/android-developer/answer/10281818)) if distributed on Google Play.
16. **Staging Environment & Test Accounts:** Please provide a staging base URL (or dedicated isolated test account) with Business Owner (2+ stores, unlocked stock, active subscription, test credits) and Cashier credentials to test `/api/v1` contracts safely.
