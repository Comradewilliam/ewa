# Previous Evidence to Official API Comparison

This document reconciles the official `eWarrant Mobile API v1.0.0` specification (`https://ewarrant.co.tz/api/v1/openapi`) against prior discovery evidence (3 HAR captures, 35 screenshots, 8m19s owner video, and extracted JS/HTML references).

---

## 1. Evidence Classification Summary

| Classification | Meaning |
|---|---|
| `OFFICIALLY DOCUMENTED` | Defined in `https://ewarrant.co.tz/api/v1/openapi` (`eWarrant Mobile API v1.0.0`). |
| `PRODUCTION NETWORK CONFIRMED` | Captured in live web HAR traffic (`ewarrant.co.tz.har`, `ewarrant.co.tz2.har`, `ewarrant.co.tz3.har`). |
| `BOTH DOCUMENTED AND NETWORK CONFIRMED` | Both in OpenAPI `v1` and confirmed in live HAR traffic with matching contract. *(Currently **0** endpoints—HAR captures hit legacy web `/api/*`, not `/api/v1/*`.)* |
| `FRONTEND REFERENCE ONLY` | Found only in web JS/HTML strings (`app.js`, `import-wizard.js`, `login.html`, etc.). |
| `UNKNOWN` | Not present in either OpenAPI `v1` or HAR captures. |

---

## 2. Endpoint-by-Endpoint Comparison

| Prior Reference / Capability | Official `/api/v1` Equivalent | Classification | Important Differences & Findings |
|---|---|---|---|
| `GET /api/notifications/state` (HAR 1–3) | `GET /api/v1/notifications` + `POST /api/v1/devices/push-token` | Web: `PRODUCTION NETWORK CONFIRMED`<br>Mobile v1: `OFFICIALLY DOCUMENTED` | **Different contract:** Web polls `/api/notifications/state` (cookie+CSRF returning `support` & `sender_id` unread counts). Mobile `/api/v1` provides paginated `GET /notifications` and push token registration (`POST /devices/push-token`) instead. |
| `GET /api/sms/logs` (HAR 3) | `GET /api/v1/sms/campaigns` (only SMS list in v1); `sms-logs` in `web-session` | Web: `PRODUCTION NETWORK CONFIRMED`<br>Mobile v1: `UNKNOWN` (for SMS logs) | Legacy `GET /api/sms/logs` is **not** in `/api/v1`. Mobile v1 has `GET /sms/campaigns` (unpaginated params) and delegates `sms-logs` to `POST /auth/web-session`. |
| `/api/auth/login` (`app.js`, `login.html`) | `POST /api/v1/auth/login` | Web JS: `FRONTEND REFERENCE ONLY`<br>Mobile v1: `OFFICIALLY DOCUMENTED` | Mobile v1 uses Bearer access/refresh tokens (`expires_at`, `refresh_token` rotation, `device_id`, `platform`, `X-App-Variant`), NOT web `PHPSESSID` + CSRF. |
| `/api/auth/logout` (`dashboard.html`) | `POST /api/v1/auth/logout` | Web JS: `FRONTEND REFERENCE ONLY`<br>Mobile v1: `OFFICIALLY DOCUMENTED` | Explicitly `POST` revoking the current device session under `bearerAuth`. |
| `/api/auth/register` (`register.php`) & Forgot Password | **None in `/api/v1`** | Web JS: `FRONTEND REFERENCE ONLY`<br>Mobile v1: `UNKNOWN` / Missing | Registration and password reset are **not** included in Mobile API v1. |
| `/api/context/active-store` (`app.js`) | `PUT /api/v1/context/store` + `store_id` query/body | Web JS: `FRONTEND REFERENCE ONLY`<br>Mobile v1: `OFFICIALLY DOCUMENTED` | Mobile v1 uses `PUT /context/store` (returns updated `Context`) **and** accepts `store_id` (`int` or `"all"`) on individual read/write endpoints. |
| `/api/customers/search` (`app.js`) | `GET /api/v1/customer-suggestions` & `GET /api/v1/customers` | Web JS: `FRONTEND REFERENCE ONLY`<br>Mobile v1: `OFFICIALLY DOCUMENTED` | Mobile v1 splits autosuggest (`/customer-suggestions?search=...&store_id=...`, `minLength: 2`) from paginated customer listing (`GET /customers`). |
| `/api/products/search` (`app.js`) | `GET /api/v1/product-suggestions` (`stock_only` bool) | Web JS: `FRONTEND REFERENCE ONLY`<br>Mobile v1: `OFFICIALLY DOCUMENTED` | Adds `stock_only` boolean filter to toggle between catalog products and approved stock products. |
| `/api/warrants/create` (`create-warrant.php`) | `GET /api/v1/warrants/form-options` + `POST /api/v1/warrants` | Web JS: `FRONTEND REFERENCE ONLY`<br>Mobile v1: `OFFICIALLY DOCUMENTED` | Official schema confirms `Idempotency-Key` UUID requirement, `rows[]` (multi-item support!), `record_as_sale`, `notification_mode`, and optional `create_invoice_document` (`invoice \| receipt \| proforma`) in one warrant call! |
| `/api/commerce/catalog` (`app.js` L486) | `GET /api/v1/stock/products` & `POST /api/v1/stock/receipts` | Web JS: `FRONTEND REFERENCE ONLY`<br>Mobile v1: `OFFICIALLY DOCUMENTED` | Mobile v1 exposes approved stock listing and stock receipt creation, plus read-only `GET /purchases`, `GET /returns`, `GET /finance/entries`, and read/write `/sales`. |
| `/api/imports/preview` (`import-wizard.js`) | `POST /auth/web-session` (`google-contacts`) | Web JS: `FRONTEND REFERENCE ONLY`<br>Mobile v1: `UNKNOWN` (native) / `OFFICIALLY DOCUMENTED` (handoff) | Google Contacts import has no native REST endpoint in v1; handled via `web-session` browser handoff. |
| `ewarrant.co.tz/{hash}` (HAR 3 SMS link) | **None in `/api/v1`** | Public link: `PRODUCTION NETWORK CONFIRMED`<br>Mobile v1: `UNKNOWN` | No public unauthenticated verification JSON API exists in `/api/v1`. |

---

## 3. Major Architectural & Domain Differences Discovered

1. **Zero Overlap Between Legacy HAR Endpoints and `/api/v1`:**  
   The two HAR-confirmed endpoints (`/api/notifications/state`, `/api/sms/logs`) are web session-cookie routes, whereas `/api/v1` is a dedicated **Bearer-token Mobile API** with completely different paths, envelope shapes (`{ success, data, meta }`), and idempotency rules.
2. **Stock Entitlement Fields Revealed in `Dashboard` Schema:**  
   Previous discovery saw only locked UI copy (`"Unlock Stock Dashboard for free"` / `"Stock Dashboard ni bure – nunua credits mara moja tu"`). The official `Dashboard` schema adds four concrete fields: `trial_active`, `stock_subscription_active`, `stock_dashboard_access`, and `stock_access_model`—suggesting a richer/possibly evolved subscription/trial/access model on the backend that requires client clarification.
3. **Push Notifications Are Officially Supported (`POST /devices/push-token`):**  
   Earlier client scope treated FCM push notifications as deferred (`P4`), yet `/api/v1` explicitly includes `POST /devices/push-token` (`token`, `enabled`) and `GET /notifications`.
4. **Second App Variant (`X-App-Variant: ewarrant | sasiws`):**  
   Not seen anywhere in prior discovery; indicates multi-brand or sister-app support (`sasiws`) on the same `/api/v1` backend.
5. **Single-Call Warrant + Sale + Invoice Creation:**  
   `WarrantCreateRequest` supports multi-item `rows[]`, `record_as_sale`, and `create_invoice_document` (`invoice | receipt | proforma`) simultaneously—not visible in earlier locked screenshots.
6. **40-Module Hybrid Web Handoff (`POST /auth/web-session`):**  
   Instead of native JSON CRUD for every admin/settings/billing/stock screen, `/api/v1` intentionally provides a 2-minute single-use browser handoff covering 40 web modules.
