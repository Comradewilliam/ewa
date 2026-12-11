# Flutter Integration Readiness Assessment

**Target API:** `eWarrant Mobile API v1.0.0` (`https://ewarrant.co.tz/api/v1`)  
**Assessment Date:** 2026-12-11

---

## 1. Integration Capability Scorecard

| Integration Dimension | Readiness | Documented Support | Architecture / Engineering Impact |
|---|---|---|---|
| **Native Mobile Authentication** | **Ready (Login/Refresh/Logout)** / **Gaps (Register/Reset)** | `POST /auth/login`, `POST /auth/refresh` (rotating), `POST /auth/logout`, `X-App-Variant` header, 15-min access token expiry. | Do **not** implement cookie/CSRF auth for `/api/v1`. Implement `Bearer` token header injection + single-flight refresh-token rotation lock. Registration and Forgot Password must stay web-browser linked unless added to `/api/v1`. |
| **Secure Token Storage** | **Ready** | `access_token` (`writeOnly`), `refresh_token` (`writeOnly`), `expires_at` (`date-time`). | Store tokens in `flutter_secure_storage` (Android Keystore). Treat `access_token` as opaque (`bearerFormat: eWarrant access token`, **do not assume JWT**). |
| **Role-Based Navigation** | **Partial (Needs Schema Keys)** | `AuthData`, `GET /me`, `GET /context` return `user`, `business`, `permissions: string[]`, `stores`, `active_store_id`. | Inner keys of `user`, `business`, and exact string values in `permissions[]` are undocumented (`additionalProperties: true`). Flutter route guards cannot finalize permission key constants until sample payloads or schema enums are supplied. |
| **Business Owner Workflows** | **Hybrid (Core Native + Web Handoff)** | Core operations (`Dashboard`, `Warrants`, `Sales`, `Invoices`, `Stock` read+receipts, `Customers` read) have native JSON APIs; 40 web modules are supported via `POST /auth/web-session`. | Architectural decision required: confirm whether admin/settings/billing/management modules should open via `POST /auth/web-session` in Chrome Custom Tabs / WebView or wait for native REST endpoints. |
| **Cashier Workflows** | **Partial** | Same `/api/v1` endpoints with server-enforced `permissions[]`, `403 Forbidden`, and `StoreIdQuery`. | Confirm exact Cashier `role` value, `permissions[]` strings, how buying price/profit redaction behaves in `GET /warrants`/`/sales`/`/stock/products`, and whether Cashiers may use `POST /auth/web-session`. |
| **Multi-Store Context** | **Ready (With Clarification)** | `PUT /context/store` (`store_id`: int \| `"all"` \| `null`) **plus** `store_id` query/body param on scoped endpoints. | Clarify precedence between device-level `PUT /context/store` and per-request `store_id`, and handle `POST /invoices` & `POST /stock/receipts` requiring `store_id >= 1` for single-location merchants (`active_store_id: null`). |
| **JSON API Operations** | **Ready (With Untyped Payloads)** | Consistent `{ success, data, meta }` and `{ success: false, error, meta }` envelopes; `Pagination` envelope on `list*`; `Idempotency-Key` UUID on mutations. | Strongly typed DTOs can be built for `LoginRequest`, `WarrantCreateRequest`, `SaleCreateRequest`, `StockReceiptCreateRequest`, `InvoiceCreateRequest`, `Dashboard`, `CreditBalances`, `ErrorEnvelope`, and `Pagination`. List item models (`warrants`, `customers`, `sales`, `invoices`, `stock/products`, `purchases`, `returns`, `notifications`, `sms/campaigns`, `support/conversations`, `finance/entries`) and `/warrants/form-options`, `/subscriptions/status`, `/reports/warrants`, `/auth/web-session` response `data` shapes require sample JSON responses before finalizing DTOs. |
| **File Uploads & Downloads** | **Not Supported in `/api/v1`** | Zero `multipart/form-data` or binary download endpoints exist in OpenAPI `v1`. | Store/business logo uploads and PDF/PNG/CSV exports cannot be done natively via `/api/v1`; must use `web-session` handoff or wait for dedicated endpoints. |
| **Error Handling** | **Ready (Needs `error.code` Catalog)** | `ErrorEnvelope` (`code`, `message`, optional `fields` map), `401`, `403`, `409`, `422`, `429` (`Retry-After`). | `Dio` `ErrorInterceptor` should map `error.fields` to form fields, treat `409` as idempotency conflict (generate new UUID only for new user actions, reuse UUID only when retrying identical payload), and respect `Retry-After` on `429`. Still need backend `error.code` list to distinguish `403` permission vs entitlement errors. |
| **Payment Integration** | **Not Supported Natively in `/api/v1`** | `GET /credits/balances` and `GET /subscriptions/status` are read-only; `credits` and `subscriptions` appear in `POST /auth/web-session`. | Native Selcom USSD initiation/polling endpoints are **not** in `/api/v1`. Purchasing flows would rely on `web-session` browser handoff (and still remain subject to Google Play Billing policy & distribution channel confirmation: [9858738](https://support.google.com/googleplay/android-developer/answer/9858738), [10281818](https://support.google.com/googleplay/android-developer/answer/10281818)). |

---

## 2. Recommended Updates to Provisional Flutter Architecture (`docs/engineering/flutter-architecture.md`)

1. **Replace Provisional Cookie/CSRF Auth Strategy with `/api/v1` Bearer + Refresh Rotation:**
   - Implement `TokenAuthInterceptor` using `Authorization: Bearer <access_token>` and `expires_at` proactive/reactive refresh via `POST /api/v1/auth/refresh`.
   - Add a **single-flight refresh lock** (`Completer`) so parallel `401` calls never reuse a rotated `refresh_token`.
   - Remove CSRF header logic for `/api/v1` calls.
2. **Implement `IdempotencyInterceptor` / Per-Action UUID Keys:**
   - Attach a fresh UUID v4 `Idempotency-Key` header per logical mutation (`POST /warrants`, `/stock/receipts`, `/sales`, `/invoices`).
   - If a user retries the exact same failed network submission, reuse the same `Idempotency-Key`; if the payload changes, generate a new UUID to avoid `409 IdempotencyConflict`.
3. **Add `X-App-Variant` Header Support:**
   - Configure `ewarrant` via flavor/environment config on `POST /auth/login`.
4. **Add `WebSessionHandoffService` (`POST /auth/web-session`):**
   - Support launching the 2-minute single-use browser handoff via `flutter_custom_tabs` / Android Custom Tabs for modules not yet exposed as native JSON endpoints (if approved by Product/Engineering Lead).
5. **Re-evaluate Push Notifications Scope:**
   - Because `POST /devices/push-token` is officially documented in `/api/v1`, confirm with the client whether FCM push registration should move into MVP scope instead of polling legacy `/api/notifications/state`.
6. **Maintain Read-Only P1 Foundation Boundary:**
   - Do **not** write production API integration code until missing response schemas (`Context.user`/`business`/`permissions[]`, `ListData.items`, `/warrants/form-options`, `/auth/web-session`, `/subscriptions/status`, `/reports/warrants`) and a staging/test account are confirmed.
