# Authentication, Authorization & Security Review

**Source:** `eWarrant Mobile API v1.0.0` (`https://ewarrant.co.tz/api/v1/openapi`, OpenAPI `3.1.0`)

---

## 1. Documented Authentication Architecture (`OFFICIALLY DOCUMENTED`)

| Aspect | Official Contract Detail |
|---|---|
| **Security Scheme** | `bearerAuth` (`type: http`, `scheme: bearer`, `bearerFormat: eWarrant access token`) |
| **Authorization Header** | `Authorization: Bearer <access_token>` on all endpoints except `/health`, `/auth/login`, `/auth/refresh` |
| **Login Endpoint** | `POST /api/v1/auth/login` (`security: []`) |
| **Registration Endpoint** | **Not documented** in `/api/v1` |
| **Password Reset Endpoint** | **Not documented** in `/api/v1` |
| **Login Request Body (`LoginRequest`)** | Required: `phone` (TZ phone in local or international format), `password` (`minLength: 6`, `writeOnly`). Optional: `device_id` (`maxLength: 191`), `platform` (`android` \| `ios` \| `web` \| `unknown`), `app_version` (`maxLength: 32`), `os_version` (`maxLength: 64`), `device_name` (`maxLength: 191`). |
| **Login Optional Header** | `X-App-Variant`: `ewarrant` (default) \| `sasiws` |
| **Login Success Response (`AuthData`)** | `access_token` (`writeOnly`), `refresh_token` (`writeOnly`), `expires_at` (`date-time`), `user` (`object`), `business` (`object`), `permissions` (`string[]`), `stores` (`Store[]`), `active_store_id` (`integer \| null`). |
| **Access Token Format** | Described only as `bearerFormat: eWarrant access token`. **Whether tokens are JWTs or opaque server tokens is NOT documented.** Do not parse `access_token` client-side as a JWT. |
| **Access Token Expiration** | Documented as **15 minutes** (`securitySchemes.bearerAuth.description`) plus `expires_at` (`date-time`) in `TokenData`. |
| **Refresh Token Mechanism** | `POST /api/v1/auth/refresh` (`security: []`) accepting `{ "refresh_token": "<string>" }`. **Refresh tokens rotate after every successful refresh** and return `TokenData` (`access_token`, `refresh_token`, `expires_at`). |
| **Refresh Token Expiration / TTL** | **Not documented** in the OpenAPI spec. |
| **Logout Endpoint** | `POST /api/v1/auth/logout` (`bearerAuth` required, empty body). Revokes the current device session. |
| **CSRF Requirements** | **None documented** for `/api/v1` (Bearer token architecture; no cookie/CSRF scheme declared). |
| **Browser Handoff Endpoint** | `POST /api/v1/auth/web-session` (`bearerAuth` required) creates a **two-minute, single-use browser handoff** for a specified `module` (40-value enum) and optional `resource` UUID (for `view-warrant`). Response data schema is generic `SuccessEnvelope` (exact handoff URL/token field name undocumented). |

---

## 2. Role, Permission & Context Representation

- **Context Endpoints:** `GET /api/v1/me` and `GET /api/v1/context` both return `ContextResponse` (`user`, `business`, `permissions`, `stores`, `active_store_id`). `PUT /api/v1/context/store` updates the device's active store (`store_id`: integer `>= 1`, `"all"`, or `null`) and returns the updated `ContextResponse`.
- **What Is Documented vs. Undocumented:**
  - **Documented:** `permissions` is an array of strings (`string[]`); `stores` is an array of `{ id: integer, name: string, ... }`; `active_store_id` is `integer | null`; `Dashboard` includes `trial_active`, `stock_subscription_active`, `stock_dashboard_access`, `stock_access_model`.
  - **Undocumented (`UNKNOWN / REQUIRES CLIENT CONFIRMATION`):**
    1. Exact field keys inside `Context.user` and `Context.business` (`additionalProperties: true`).
    2. Exact role identifier string values (e.g., `business_owner` vs `cashier`) and which object holds `role`.
    3. Exact machine-readable strings inside `Context.permissions[]` (and how they map to the 23 cashier switches seen in the web UI).
    4. Whether `403 Forbidden` responses return distinct `error.code` values separating **role/permission denial** from **subscription/credit entitlement locks** or **store scope violations**.

---

## 3. Security Review & Risk Assessment

| Category | Finding | Risk / Impact | Mitigation / Action Required |
|---|---|---|---|
| **Token Handling & Storage** | Both `access_token` (15-min TTL) and rotating `refresh_token` are sensitive credentials (`writeOnly: true`). | Plaintext storage risks account takeover on rooted/compromised devices. | Store both tokens strictly in Android Keystore via `flutter_secure_storage`; clear on logout or unrecoverable `401`. |
| **Refresh Token Rotation Race Condition** | Refresh tokens **rotate after every successful refresh** (`POST /auth/refresh`). | Concurrent `401` responses in Flutter (e.g., Dashboard + Notifications + Context firing together) could send the same `refresh_token` twice; the second call would fail and prematurely log the user out. | Implement a **single-flight mutex/completer lock** in `Dio` `AuthInterceptor` so concurrent `401` retries await one shared refresh call. |
| **Opaque vs JWT Assumption** | `bearerFormat: eWarrant access token` does not confirm JWT. | Decoding the token client-side for `exp` or `role` would crash if tokens are opaque. | Treat tokens as opaque strings; read expiry from `expires_at` and role/permissions from `AuthData` / `GET /context`. |
| **Missing Rate Limit Coverage** | `429 RateLimited` (`Retry-After`) is documented **only** on `POST /auth/login`. | Other sensitive endpoints (`/auth/refresh`, `/auth/web-session`, mutations) may also enforce undocumented rate limits. | Handle `429` + `Retry-After` globally in `Dio` error mapping, not only on login. |
| **Web Session Handoff Sensitivity** | `POST /auth/web-session` generates a 2-minute, single-use browser handoff. | If opened in an insecure browser or logged in URL history/analytics, a short-lived handoff link could expose an authenticated web session. | Launch handoff URLs only via secure ephemeral Custom Tabs / WebView without logging query tokens, and confirm exact handoff payload & cookie isolation with backend team. |
| **Authorization Error Ambiguity** | Spec defines `Unauthorized` (`401`) and `Forbidden` (`403`) using generic `ErrorEnvelope` (`code`, `message`), without enumerating `error.code` values. | App cannot reliably distinguish missing Cashier permission vs expired subscription vs store-access restriction solely from HTTP `403`. | Request documented `error.code` catalog from backend; avoid hardcoding `403` sub-reasons until confirmed. |
| **Multi-App Variant Header** | `X-App-Variant` supports `ewarrant` and `sasiws`. | Sending wrong or missing variant header could alter tenant/brand behavior or push routing if backend enforces variant rules. | Pin `X-App-Variant: ewarrant` via build flavor config after confirming backend behavior. |
| **API Version Compatibility** | Base URL is versioned (`/api/v1`), and `GET /health` returns `version: "v1"`. | Future breaking changes require `/api/v2` or deprecation headers. | Keep base URL `/api/v1` configurable per environment and monitor `error.code` for client version/deprecation errors. |
