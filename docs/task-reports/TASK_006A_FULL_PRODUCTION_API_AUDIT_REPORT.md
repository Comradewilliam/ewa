# TASK 006A — FULL PRODUCTION API DOCUMENTATION AUDIT REPORT

- **Project:** eWarrant Native Android Application (`ewarrant_mobile`)
- **Repository:** `Comradewilliam/ewa`
- **Branch:** `feature/flutter-foundation`
- **Audit Date & Time:** `2026-12-14T09:08:42+03:00` (EAT / UTC+03:00)
- **Production Documentation URL:** `https://ewarrant.co.tz/api/v1/docs`
- **Production OpenAPI URL:** `https://ewarrant.co.tz/api/v1/openapi`
- **Primary Screen Recording Audited:** `../ewa-reference/screens/20261213-0804-30.3105581.mp4` (`00:17:18.21`)
- **Safety Posture:** Strictly read-only documentation & codebase inspection. Zero production write operations, zero `Try it out` executions performed by the auditor, and zero credentials or tokens exposed.

---

## 1. Executive Summary

This report documents a fresh, independent audit of the production **eWarrant Mobile API (`v1.0.0`, OpenAPI `3.1.0`)**, combining:
1. A complete, end-to-end review of the newly supplied **17-minute 18-second** screen recording (`20261213-0804-30.3105581.mp4`, reviewed in three 6-minute segments covering `00:00` through `17:18.21`).
2. A live read-only retrieval of `https://ewarrant.co.tz/api/v1/docs` and `https://ewarrant.co.tz/api/v1/openapi` on `2026-12-14T09:08:42+03:00`.
3. A byte-for-byte cross-check against `../ewa-reference/ewarrant-openapi.yaml` and a full code/report gap analysis against the existing Flutter application (`ewa/`) and prior Task 005 / Task 006A–R3 deliverables.

### Key Verified Findings
- **Specification Parity:** Live `https://ewarrant.co.tz/api/v1/openapi` and local `../ewa-reference/ewarrant-openapi.yaml` are **byte-for-byte identical** (`29,506` bytes, `789` lines, SHA-256 `F02F2A95ADAA96B0ACF47429CDB47CDFDB5FD85870B4D2CE26D7C8941F9061CA`), and match the Swagger UI shown throughout the `17:18` recording.
- **API Surface Area:** **31 documented HTTP operations** across **28 distinct paths** and **19 tags** (`21 GET`, `9 POST`, `1 PUT`), with **3 public operations** (`GET /health`, `POST /auth/login`, `POST /auth/refresh`) and **28 authenticated operations** (`bearerAuth`).
- **Four Idempotent Mutations:** Exactly four write operations require a UUID `Idempotency-Key` header: `POST /warrants`, `POST /stock/receipts`, `POST /sales`, and `POST /invoices`.
- **Hybrid Web Handoff:** `POST /auth/web-session` issues a two-minute, single-use authenticated browser handoff across **40 named web modules**, including `view-warrant` (which requires a `resource` UUID).
- **Critical Gaps Blocking Upcoming Mobile Modules:**
  - **QR & Public Verification:** **0** public or authenticated hash-code lookup, QR verification, or QR generation endpoints exist in OpenAPI v1. The existing `https://ewarrant.co.tz/{hash_code}` URL is a public PHP webpage (`verify.php`), not an `/api/v1` JSON endpoint.
  - **Single Warrant Details & PDF Downloads:** **0** `GET /warrants/{id}` endpoints, **0** PDF/binary download endpoints (`application/pdf`), and **0** file/image upload or merchant logo endpoints exist in OpenAPI v1.
  - **Untyped Payloads:** `Context.user`, `Context.business`, `Store` extra fields, all **13** `ListData.items` arrays, and **10** `SuccessResponse` operations (`POST /auth/web-session`, `GET /warrants/form-options`, `POST /warrants`, `POST /stock/receipts`, `POST /sales`, `POST /invoices`, `POST /auth/logout`, `POST /devices/push-token`, `GET /subscriptions/status`, `GET /reports/warrants`) are untyped in the OpenAPI schema.
- **Video-Only Live Runtime Evidence (Not Visible in YAML Alone):** During the recording, the recorder executed `Try it out` on `GET /health` (`00:19–00:43`), `POST /auth/web-session` with dummy `Bearer 1234` (`01:30–02:18`), and `GET /reports/warrants` with dummy `Bearer 1234` (`12:34–12:48`), exposing live production HTTP headers (`LiteSpeed`, `HSTS`, `CSP`, `X-Request-Id`, CORS `Access-Control-Allow-Headers`), confirming `error.code: "invalid_token"` on `401`, confirming `meta.server_time` is omitted on live `401` responses (consistent with it being optional in `ResponseMeta`), and confirming `GET /reports/warrants` returns an **undocumented `401`** when unauthenticated.
- **Current Flutter App Coverage:** The hardened Flutter foundation (`feature/flutter-foundation`, `HEAD 42bef03`) integrates **6 of 31** operations (`POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout`, `GET /context`, `GET /me` implemented; `GET /health` has model & policy only). All other 25 operations are not yet wired into feature repositories/UI.

---

## 2. Audit Scope and Sources

### Evidence Classification Legend
Throughout this report, statements are explicitly distinguished by source:
- **Verified (Live OpenAPI):** Directly confirmed from `https://ewarrant.co.tz/api/v1/openapi` and `https://ewarrant.co.tz/api/v1/docs` retrieved on `2026-12-14T09:08:42+03:00`.
- **Observed (Video):** Directly observed in `20261213-0804-30.3105581.mp4` with exact timeline timestamps.
- **Verified (Code / Repo):** Directly confirmed from `ewa/lib/**`, `ewa/test/**`, and `ewa/docs/**`.
- **Observed (Reference Web/PDF):** Confirmed from `../ewa-reference/verify.php`, `router.php`, and `warranty_10860_20261111.pdf` (reference web artifacts, **not** `/api/v1` contracts).
- **Inference / Gap / Unknown:** Analytical conclusion or missing specification detail requiring backend/client confirmation.

### Inspected Sources
| Source | Location / URL | Purpose |
|---|---|---|
| Production OpenAPI YAML (Live) | `https://ewarrant.co.tz/api/v1/openapi` | Authoritative current API contract (`29,506` bytes) |
| Production Swagger Docs HTML (Live) | `https://ewarrant.co.tz/api/v1/docs` | Swagger UI configuration (`3,272` bytes) |
| Screen Recording (Primary, ~17 min) | `../ewa-reference/screens/20261213-0804-30.3105581.mp4` | Complete Swagger UI walkthrough & live `Try it out` observations |
| Local OpenAPI Copy | `../ewa-reference/ewarrant-openapi.yaml` | Baseline parity comparison (`29,506` bytes) |
| Reference Web & PDF Samples | `../ewa-reference/verify.php`, `router.php`, `warranty_10860_20261111.pdf` | QR URL structure, public web verification, PDF field inventory |
| Flutter Application Codebase | `ewa/lib/**`, `ewa/test/**` | Integration gap analysis & auth/security audit |
| Prior Audit & Task Reports | `ewa/docs/api-audit/*.md`, `ewa/docs/task-reports/TASK_006A*.md`, `ewa/docs/engineering/task-005*.md` | Gap comparison & verification of prior decisions |

---

## 3. Video Identification and Full Review Coverage

### Candidate Recordings Found
Inspection of `../ewa-reference/screens/` (no separate `ref/screens/` directory exists in the workspace) identified **two** `.mp4` files:

| Filename | Size (Bytes) | Duration | Resolution | Frame Rate | Role |
|---|---|---|---|---|---|
| **`20261213-0804-30.3105581.mp4`** | `1,025,620,353` (~978.11 MiB) | **`00:17:18.21`** | `1918 × 958` | `30.00 fps` | **Selected — Newly supplied ~17-minute API docs recording** |
| `Recording 2026-11-25 014140.mp4` | `485,411,645` (~462.92 MiB) | `00:08:19` | N/A (not selected) | N/A | Previously inspected ~8-minute web UI recording (excluded) |

### Selected Video Technical Metadata (`ffmpeg` Probe)
- **Exact Path:** `c:\Users\hp\Documents\ewarranty-project\ewa-reference\screens\20261213-0804-30.3105581.mp4`
- **Container / Creation Time:** MP4 (`mp42` / `mp41isom`), `creation_time: 2026-12-13T08:04:35Z`
- **Duration:** `00:17:18.21` (`1,038.21` seconds)
- **Video Stream:** H.264 (Main, `avc1`), `yuv420p` progressive, `1918 × 958`, `30 fps`, `7,708 kb/s`
- **Audio Stream:** AAC (LC), `48000 Hz`, stereo, `192 kb/s` (no spoken narration; screen-only navigation)
- **Completeness:** Complete recording from top of `https://ewarrant.co.tz/api/v1/docs/#/` down to the final schema (`InvoiceCreateRequest`) at the bottom of the page (`17:18.21`).
- **Review Method:** Split into three sequential 6-minute segments (`00:00–06:00`, `06:00–12:00`, `12:00–17:18.21`) at `10 fps` (`1280px` width) in the scratch directory and watched continuously from `00:00` to `17:18.21` before proceeding to live OpenAPI and codebase inspection. Every visible section, scroll, dropdown, expanded response, and schema was clearly readable; no sections required guessing.

### Mandatory Video-Review Coverage Table

| Video time range | Documentation section/page | What was inspected | Review status |
|---|---|---|---|
| `00:00–00:08` | Header, API Info & Servers (`eWarrant Mobile API 1.0.0 OAS 3.1`) | Banner links (`Download OpenAPI`, `Service health`), description text, envelope rules, `Servers` dropdown (`https://ewarrant.co.tz/api/v1 - Production`), `Authorize` button (already unlocked/populated) | Complete |
| `00:08–00:48` | **Service** (`GET /health`) | Expanded `GET /health`, inspected `200` example, observed recorder clicking `Try it out` → `Execute` (`200 OK`, `1104 ms`, live response body & HTTP headers), collapsed | Complete |
| `00:48–02:23` | **Authentication** (`POST /auth/login`, `/refresh`, `/logout`, `/web-session`) | Viewed collapsed summaries for `login`, `refresh`, `logout`; expanded `POST /auth/web-session`, inspected request example & `200`/`401`/`422` examples; observed recorder executing `Try it out` with dummy `Bearer 1234` → live `401` (`invalid_token`) & CORS headers; collapsed tag | Complete |
| `02:23–03:32` | **Context** (`GET /me`, `GET /context`, `PUT /context/store`) | Expanded `GET /me` (`200` & `401` examples); noted `GET /context` collapsed; expanded `PUT /context/store` (`store_id` body, `200`/`403`/`422` examples); collapsed | Complete |
| `03:32–04:09` | **Dashboard** (`GET /dashboard`) | Expanded `GET /dashboard`, `store_id` query param (`integer \| string` or `all`), `200` metrics & stock flags example, `401` error example; collapsed | Complete |
| `04:09–05:54` | **Warrants** (`GET /warrants/form-options`, `GET /warrants`, `POST /warrants`) | Expanded `GET /warrants/form-options` (`200`/`403`); expanded `GET /warrants` (`page`, `per_page`, `search`, `store_id`, `200` paginated list, `403`); expanded `POST /warrants` (`Idempotency-Key` UUID header, full request body, `200`/`201`/`409`/`422`) | Complete |
| `05:54–06:51` | **Suggestions** (`GET /customer-suggestions`, `GET /product-suggestions`) | Expanded `GET /customer-suggestions` (`search*`, `store_id`, `200`/`403`); expanded `GET /product-suggestions` (`search*`, `store_id`, `stock_only` default `false`, `200`/`403`) | Complete |
| `06:51–07:20` | **Customers** (`GET /customers`) | Expanded `GET /customers` (`page`, `per_page`, `search`, `200` paginated list, `403`) | Complete |
| `07:20–08:21` | **Stock** (`GET /stock/products`, `POST /stock/receipts`) | Expanded `GET /stock/products` (`page`, `per_page`, `search`, `store_id`, `200`/`403`); expanded `POST /stock/receipts` (`Idempotency-Key`, `store_id`, `rows[]`, `200`/`409`/`422`) | Complete |
| `08:21–09:24` | **Sales** (`GET /sales`, `POST /sales`) | Expanded `GET /sales` (`page`, `per_page`, `search`, `store_id`, `200`); expanded `POST /sales` (`Idempotency-Key`, `store_id`, `customer_name`, `phone`, `payment_mode`, `create_warrant`, `warranty_days`, `rows[]`, `200`/`409`/`422`) | Complete |
| `09:24–10:26` | **Invoices** (`GET /invoices`, `POST /invoices`) | Expanded `GET /invoices` (`page`, `per_page`, `search`, `store_id`, `200`); expanded `POST /invoices` (`Idempotency-Key`, `store_id`, `document_type`, `customer_name`, `phone`, `notification_mode`, `rows[]`, `200`/`409`/`422`) | Complete |
| `10:26–10:47` | **Purchases** (`GET /purchases`) | Expanded `GET /purchases` (`page`, `per_page`, `search`, `store_id`, `200` paginated list) | Complete |
| `10:47–11:04` | **Returns** (`GET /returns`) | Expanded `GET /returns` (`page`, `per_page`, `search`, `store_id`, `200` paginated list) | Complete |
| `11:04–11:40` | **Notifications** (`GET /notifications`, `POST /devices/push-token`) | Expanded `GET /notifications` (`page`, `per_page`, `200`); expanded `POST /devices/push-token` (`token`, `enabled`, `200`/`422`) | Complete |
| `11:40–11:58` | **Credits** (`GET /credits/balances`) | Expanded `GET /credits/balances` (no params, `200` with `sms`, `warrant`, `whatsapp`) | Complete |
| `11:58–12:14` | **Subscriptions** (`GET /subscriptions/status`) | Expanded `GET /subscriptions/status` (no params, `200` generic `SuccessEnvelope`) | Complete |
| `12:14–12:32` | **SMS** (`GET /sms/campaigns`) | Expanded `GET /sms/campaigns` (no params, `200` paginated list, `403`) | Complete |
| `12:32–13:05` | **Reports** (`GET /reports/warrants`) | Expanded `GET /reports/warrants`; observed previously executed `Try it out` response (`401 Undocumented`, `invalid_token`, LiteSpeed headers) plus documented `200`/`403` | Complete |
| `13:05–13:17` | **Support** (`GET /support/conversations`) | Expanded `GET /support/conversations` (no params, `200` paginated list) | Complete |
| `13:17–13:33` | **Finance** (`GET /finance/entries`) | Expanded `GET /finance/entries` (no params, `200` paginated list, `403`) | Complete |
| `13:33–17:18` | **Schemas** (All 24 component schemas, final segment) | Expanded every schema sequentially: `SuccessEnvelope` (`13:42`), `ErrorEnvelope` (`13:50`), `ResponseMeta` (`13:58`), `ApiError` (`14:02`), `Health` (`14:07`), `TokenData` (`14:11`), `AuthData` (`14:14`), `Context` (`14:28`), `Store` (`14:37`), `Dashboard` (`14:42`), `CreditBalances` (`14:54`), `ListData` (`14:59`), `Pagination` (`15:04`), `LoginRequest` (`15:11`), `RefreshRequest` (`15:28`), `StoreContextRequest` (`15:32`), `WebSessionRequest` (`15:37`, all 40 module enum values `#0–#39` + `resource` UUID), `PushTokenRequest` (`16:02`), `WarrantCreateRequest` (`16:08`), `WarrantItemInput` (`16:35`), `SaleCreateRequest` (`16:41`), `SaleItemInput` (`16:55`), `StockReceiptCreateRequest` (`17:02`), `InvoiceCreateRequest` (`17:08–17:18`) | Complete (verified through final frame `17:18.21`) |

---

## 4. Video Timeline and Documentation Navigation

### Notable Observations from Video Navigation
1. **Endpoints Left Collapsed in Video (Verified via Live OpenAPI):** The recorder did not expand `POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout`, or `GET /context` during the walkthrough (`00:48–00:58`, `02:23–03:00`), though their request/response schemas (`LoginRequest`, `RefreshRequest`, `TokenData`, `AuthData`, `Context`) were all expanded in the Schemas section (`14:11–15:32`). All four operations were independently verified in full from live `https://ewarrant.co.tz/api/v1/openapi`.
2. **Live Production Runtime Evidence Captured in Video (`Try it out` Executed by Recorder):**
   - **`00:19–00:43` (`GET /health`):** Returned HTTP `200` (`1104 ms`) with `server_time: "2026-12-13T11:05:03+03:00"` (confirming East Africa Time `+03:00` ISO-8601 format), `server: litespeed`, `cache-control: no-store`, `strict-transport-security: max-age=31536000`, `x-content-type-options: nosniff`, `x-frame-options: SAMEORIGIN`, `x-request-id` matching `meta.request_id`, and `permissions-policy: camera=(self),microphone=(),geolocation=(),usb=()`.
   - **`01:30–02:18` (`POST /auth/web-session` with dummy `Authorization: Bearer 1234`):** Returned HTTP `401` with body:
     ```json
     {
       "success": false,
       "error": { "code": "invalid_token", "message": "Authentication token is invalid." },
       "meta": { "request_id": "abe2acccc677ce72f4ff0ebd807fc2" }
     }
     ```
     Response headers also confirmed CORS policy:
     - `access-control-allow-origin: https://ewarrant.co.tz`
     - `access-control-allow-methods: GET,POST,PUT,OPTIONS`
     - `access-control-allow-headers: Authorization,Content-Type,Idempotency-Key,X-App-Variant`
   - **`12:34–12:48` (`GET /reports/warrants` with dummy `Authorization: Bearer 1234`):** Returned HTTP `401` labeled **`Undocumented`** by Swagger UI, with the same `invalid_token` error envelope (`meta` containing only `request_id`, without `server_time`).

---

## 5. Production OpenAPI Metadata

| Metadata Field | Verified Value |
|---|---|
| **Inspection Timestamp** | `2026-12-14T09:08:42+03:00` |
| **OpenAPI Specification Version** | `3.1.0` |
| **API Title** | `eWarrant Mobile API` |
| **API Specification Version** | `1.0.0` |
| **Summary** | `Secure mobile access to eWarrant business workflows` |
| **Contact** | `eWarrant Support` (`https://ewarrant.co.tz`) |
| **Server URLs** | `https://ewarrant.co.tz/api/v1` (`Production`) — **no staging/sandbox server URL documented** |
| **Swagger UI Configuration (`/api/v1/docs`)** | `swagger-ui-dist@5`, `url: '/api/v1/openapi'`, `deepLinking: true`, `displayRequestDuration: true`, `docExpansion: 'list'`, `filter: true`, `persistAuthorization: false`, `tryItOutEnabled: false` |
| **Live Spec Byte Size / Lines** | `29,506` bytes / `789` lines (`Content-Type: application/yaml; charset=utf-8`) |
| **Live Spec SHA-256** | `F02F2A95ADAA96B0ACF47429CDB47CDFDB5FD85870B4D2CE26D7C8941F9061CA` |
| **Local Spec (`../ewa-reference/ewarrant-openapi.yaml`) SHA-256** | `F02F2A95ADAA96B0ACF47429CDB47CDFDB5FD85870B4D2CE26D7C8941F9061CA` (**Exact 100% match**) |
| **Differences Across Video vs Live vs Local** | **Zero schema/path differences.** Only difference is that the video additionally displays live `Try it out` responses executed by the recorder on `GET /health`, `POST /auth/web-session`, and `GET /reports/warrants`. |

### Aggregate Counts (Cross-Checked Against Live OpenAPI YAML)
- **Tags:** `19`
- **Distinct Paths:** `28`
- **Total Operations:** `31` (`21 GET`, `9 POST`, `1 PUT`, `0 PATCH`, `0 DELETE`)
- **Public Operations (`security: []`):** `3`
- **Authenticated Operations (`bearerAuth`):** `28`
- **Idempotency-Key Required Operations:** `4`
- **Reusable Components:** `1` security scheme, `7` parameters, `13` responses, `24` schemas

---

## 6. Complete Endpoint Inventory

> **Note on Roles/Permissions:** The OpenAPI specification does **not** enumerate explicit role names or permission strings for any individual endpoint. Where `403 Forbidden` is documented, the description states generically *"Authenticated account lacks the required permission or store access"*. Accordingly, per-endpoint role/permission names are recorded as `Not specified in API documentation`.
>
> **Note on Path Parameters:** **0** endpoints in OpenAPI v1 define path parameters.

| # | Method | Path | Tag | Operation ID & Summary | Auth | Roles / Perms | Query / Header Params | Request Body | Success Status & Schema | Documented Errors | Read-Only / Mutating | Idempotency-Key | Examples |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `GET` | `/health` | Service | `getHealth` — Check API and database health | Public (`security: []`) | None | None | None | `200` `HealthResponse` (`Health`) | None documented | Read-only | No | Auto-generated |
| 2 | `POST` | `/auth/login` | Authentication | `login` — Sign in with phone number and password | Public (`security: []`) | None | Header: `X-App-Variant` (opt, `ewarrant`\|`sasiws`) | `LoginRequest` (req) | `200` `AuthResponse` (`AuthData`) | `401`, `422`, `429` (`Retry-After`) | Mutating (creates session) | No | Yes (`android` example) |
| 3 | `POST` | `/auth/refresh` | Authentication | `refreshAccessToken` — Rotate a refresh token and issue a new access token | Public (`security: []`) | Refresh token holder | None | `RefreshRequest` (req) | `200` `TokenResponse` (`TokenData`) | `401` | Mutating (rotates token) | No | Auto-generated |
| 4 | `POST` | `/auth/logout` | Authentication | `logout` — Revoke the current device session | `bearerAuth` | Authenticated user | None | None | `200` `SuccessResponse` (untyped `data`) | `401` | Mutating (revokes session) | No | Auto-generated |
| 5 | `POST` | `/auth/web-session` | Authentication | `createWebSession` — Create a two-minute, single-use browser handoff | `bearerAuth` | Not specified in API documentation | None | `WebSessionRequest` (req) | `200` `SuccessResponse` (untyped `data`) | `401`, `422` | Mutating (creates handoff token) | No | Auto-generated |
| 6 | `GET` | `/me` | Context | `getMe` — Get the current authenticated context | `bearerAuth` | Not specified in API documentation | None | None | `200` `ContextResponse` (`Context`) | `401` | Read-only | No | Auto-generated |
| 7 | `GET` | `/context` | Context | `getContext` — Get user, business, permissions and allowed stores | `bearerAuth` | Not specified in API documentation | None | None | `200` `ContextResponse` (`Context`) | `401` | Read-only | No | Auto-generated |
| 8 | `PUT` | `/context/store` | Context | `updateActiveStore` — Change the active store for this device | `bearerAuth` | Store access enforced (`403`); exact perms not specified | None | `StoreContextRequest` (req) | `200` `ContextResponse` (`Context`) | `403`, `422` (`401` omitted in spec) | Mutating (device store context) | No | Auto-generated |
| 9 | `GET` | `/dashboard` | Dashboard | `getDashboard` — Get store-scoped dashboard metrics and balances | `bearerAuth` | All-store scope role-gated; exact perms not specified | Query: `store_id` (opt) | None | `200` `DashboardResponse` (`Dashboard`) | `401` | Read-only | No | Auto-generated |
| 10 | `GET` | `/warrants/form-options` | Warrants | `getWarrantFormOptions` — Get authoritative options for warrant creation | `bearerAuth` | Permission-gated (`403`); exact perms not specified | None | None | `200` `SuccessResponse` (untyped `data`) | `403` (`401` omitted) | Read-only | No | Auto-generated |
| 11 | `GET` | `/warrants` | Warrants | `listWarrants` — List accessible warrants | `bearerAuth` | Permission/store-gated (`403`); exact perms not specified | Query: `page`, `per_page`, `search`, `store_id` | None | `200` `ListResponse` (`ListData`, untyped items) | `403` (`401` omitted) | Read-only | No | Auto-generated |
| 12 | `POST` | `/warrants` | Warrants | `createWarrant` — Create a warrant using existing web domain rules | `bearerAuth` | Not specified in API documentation | Header: `Idempotency-Key` (req UUID) | `WarrantCreateRequest` (req) | `200`, `201` `SuccessResponse` (untyped `data`) | `409`, `422` (`401`/`403` omitted) | **Mutating (production data)** | **Yes (UUID)** | Auto-generated |
| 13 | `GET` | `/customer-suggestions` | Suggestions | `suggestCustomers` — Suggest customers from customer, invoice and warrant history | `bearerAuth` | Permission/store-gated (`403`); exact perms not specified | Query: `search` (req, min 2), `store_id` | None | `200` `ListResponse` (`ListData`, untyped items) | `403` (`401` omitted) | Read-only | No | Auto-generated |
| 14 | `GET` | `/product-suggestions` | Suggestions | `suggestProducts` — Suggest products from catalog or approved stock | `bearerAuth` | Permission/store-gated (`403`); exact perms not specified | Query: `search` (req, min 2), `store_id`, `stock_only` (bool, default `false`) | None | `200` `ListResponse` (`ListData`, untyped items) | `403` (`401` omitted) | Read-only | No | Auto-generated |
| 15 | `GET` | `/customers` | Customers | `listCustomers` — List business customers | `bearerAuth` | Permission-gated (`403`); exact perms not specified | Query: `page`, `per_page`, `search` | None | `200` `ListResponse` (`ListData`, untyped items) | `403` (`401` omitted) | Read-only | No | Auto-generated |
| 16 | `GET` | `/stock/products` | Stock | `listStockProducts` — List approved stock products | `bearerAuth` | Permission/store-gated (`403`); exact perms not specified | Query: `page`, `per_page`, `search`, `store_id` | None | `200` `ListResponse` (`ListData`, untyped items) | `403` (`401` omitted) | Read-only | No | Auto-generated |
| 17 | `POST` | `/stock/receipts` | Stock | `createStockReceipt` — Add stock products or quantities | `bearerAuth` | Not specified in API documentation | Header: `Idempotency-Key` (req UUID) | `StockReceiptCreateRequest` (req) | `200` `SuccessResponse` (untyped `data`) | `409`, `422` (`401`/`403` omitted) | **Mutating (inventory)** | **Yes (UUID)** | Auto-generated |
| 18 | `GET` | `/sales` | Sales | `listSales` — List sales | `bearerAuth` | Not specified in API documentation | Query: `page`, `per_page`, `search`, `store_id` | None | `200` `ListResponse` (`ListData`, untyped items) | None documented (`401`/`403` omitted) | Read-only | No | Auto-generated |
| 19 | `POST` | `/sales` | Sales | `createSale` — Create a stock-backed sale | `bearerAuth` | Not specified in API documentation | Header: `Idempotency-Key` (req UUID) | `SaleCreateRequest` (req) | `200` `SuccessResponse` (untyped `data`) | `409`, `422` (`401`/`403` omitted) | **Mutating (sales/stock/warrant)** | **Yes (UUID)** | Auto-generated |
| 20 | `GET` | `/invoices` | Invoices | `listInvoices` — List invoices, receipts and proformas | `bearerAuth` | Not specified in API documentation | Query: `page`, `per_page`, `search`, `store_id` | None | `200` `ListResponse` (`ListData`, untyped items) | None documented (`401`/`403` omitted) | Read-only | No | Auto-generated |
| 21 | `POST` | `/invoices` | Invoices | `createInvoice` — Create an invoice, receipt or proforma | `bearerAuth` | Not specified in API documentation | Header: `Idempotency-Key` (req UUID) | `InvoiceCreateRequest` (req) | `200` `SuccessResponse` (untyped `data`) | `409`, `422` (`401`/`403` omitted) | **Mutating (documents/credits)** | **Yes (UUID)** | Auto-generated |
| 22 | `GET` | `/purchases` | Purchases | `listPurchases` — List purchases | `bearerAuth` | Not specified in API documentation | Query: `page`, `per_page`, `search`, `store_id` | None | `200` `ListResponse` (`ListData`, untyped items) | None documented (`401`/`403` omitted) | Read-only | No | Auto-generated |
| 23 | `GET` | `/returns` | Returns | `listReturns` — List returns | `bearerAuth` | Not specified in API documentation | Query: `page`, `per_page`, `search`, `store_id` | None | `200` `ListResponse` (`ListData`, untyped items) | None documented (`401`/`403` omitted) | Read-only | No | Auto-generated |
| 24 | `GET` | `/notifications` | Notifications | `listNotifications` — List in-app notifications | `bearerAuth` | Not specified in API documentation | Query: `page`, `per_page` | None | `200` `ListResponse` (`ListData`, untyped items) | None documented (`401` omitted) | Read-only | No | Auto-generated |
| 25 | `POST` | `/devices/push-token` | Notifications | `registerPushToken` — Register or disable the current device push token | `bearerAuth` | Not specified in API documentation | None | `PushTokenRequest` (req) | `200` `SuccessResponse` (untyped `data`) | `422` (`401` omitted) | Mutating (device push token) | No | Auto-generated |
| 26 | `GET` | `/credits/balances` | Credits | `getCreditBalances` — Get SMS, document and WhatsApp credit balances | `bearerAuth` | Not specified in API documentation | None | None | `200` `CreditBalanceResponse` (`CreditBalances`) | None documented (`401` omitted) | Read-only | No | Auto-generated |
| 27 | `GET` | `/subscriptions/status` | Subscriptions | `getSubscriptionStatus` — Get current business subscription and entitlements | `bearerAuth` | Not specified in API documentation | None | None | `200` `SuccessResponse` (untyped `data`) | None documented (`401` omitted) | Read-only | No | Auto-generated |
| 28 | `GET` | `/sms/campaigns` | SMS | `listSmsCampaigns` — List mobile-visible SMS campaigns | `bearerAuth` | Permission-gated (`403`); exact perms not specified | None (no `page`/`per_page` declared!) | None | `200` `ListResponse` (`ListData`, untyped items) | `403` (`401` omitted) | Read-only | No | Auto-generated |
| 29 | `GET` | `/reports/warrants` | Reports | `getWarrantReport` — Get warrant counts by status | `bearerAuth` | Permission-gated (`403`); exact perms not specified | None (no `store_id` or date filters!) | None | `200` `SuccessResponse` (untyped `data`) | `403` (video proved `401` at runtime) | Read-only | No | Auto-generated |
| 30 | `GET` | `/support/conversations` | Support | `listSupportConversations` — List recent support conversations | `bearerAuth` | Not specified in API documentation | None (no `page`/`per_page` declared!) | None | `200` `ListResponse` (`ListData`, untyped items) | None documented (`401` omitted) | Read-only | No | Auto-generated |
| 31 | `GET` | `/finance/entries` | Finance | `listFinanceEntries` — List recent expense and other-income entries | `bearerAuth` | Permission-gated (`403`); exact perms not specified | None (no `page`/`per_page` declared!) | None | `200` `ListResponse` (`ListData`, untyped items) | `403` (`401` omitted) | Read-only | No | Auto-generated |

---

## 7. Detailed Request and Response Contracts

### 7.1 Reusable Parameters (`components.parameters`)
| Parameter | In | Required | Type / Constraints | Default | Used By |
|---|---|---|---|---|---|
| `X-App-Variant` (`AppVariantHeader`) | `header` | No | `string`, enum `[ewarrant, sasiws]` | `ewarrant` | `POST /auth/login` |
| `Idempotency-Key` (`IdempotencyKeyHeader`) | `header` | **Yes** | `string`, `format: uuid` | None | `POST /warrants`, `POST /stock/receipts`, `POST /sales`, `POST /invoices` |
| `page` (`PageQuery`) | `query` | No | `integer`, `minimum: 1` | `1` | `GET /warrants`, `/customers`, `/stock/products`, `/sales`, `/invoices`, `/purchases`, `/returns`, `/notifications` |
| `per_page` (`PerPageQuery`) | `query` | No | `integer`, `minimum: 1`, `maximum: 100` | `20` | Same 8 paginated list endpoints |
| `search` (`SearchQuery`) | `query` | No | `string`, `maxLength: 191` | None | `GET /warrants`, `/customers`, `/stock/products`, `/sales`, `/invoices`, `/purchases`, `/returns` |
| `search` (`SearchRequiredQuery`) | `query` | **Yes** | `string`, `minLength: 2`, `maxLength: 191` | None | `GET /customer-suggestions`, `GET /product-suggestions` |
| `store_id` (`StoreIdQuery`) | `query` | No | `oneOf: [integer (min 1), string (const: "all")]` | None | `GET /dashboard`, `/warrants`, `/customer-suggestions`, `/product-suggestions`, `/stock/products`, `/sales`, `/invoices`, `/purchases`, `/returns` |

### 7.2 Reusable Envelopes & Error Responses (`components.responses`)
- **All 31 operations** return `application/json` only (zero binary/PDF/image content types).
- **Success Envelope:** `{ "success": true, "data": <typed or untyped>, "meta": { "request_id": "<32-hex>", "server_time": "<date-time>" } }`
- **Error Envelope:** `{ "success": false, "error": { "code": "<string>", "message": "<string>", "fields"?: { "<field>": ["<msg>"] } }, "meta": { "request_id": "<32-hex>", "server_time"?: "<date-time>" } }`
- **Documented Error Components:** `401 Unauthorized`, `403 Forbidden`, `409 IdempotencyConflict`, `422 ValidationError`, `429 RateLimited` (with `Retry-After: integer` header).
- **Important Spec Inconsistency:** Three endpoints (`GET /sms/campaigns`, `GET /support/conversations`, `GET /finance/entries`) return `ListResponse` (`items` + `pagination`) without declaring `page`/`per_page` query parameters; and 21 authenticated endpoints omit `'401'` from their per-operation `responses:` blocks even though global `bearerAuth` applies (confirmed by live `401 Undocumented` on `GET /reports/warrants` in video `12:34–12:48`).

### 7.3 Domain-Specific Contract Highlights
- **Warrants Creation (`POST /warrants`):** Accepts both `200` and `201` (the only operation documenting `201`). Supports optional cross-module side effects in a single atomic call: `record_as_sale` (`boolean`), `create_invoice_document` (`boolean`), `invoice_document_type` (`invoice|receipt|proforma`), `notification_mode` (`sms|sms_whatsapp|whatsapp`), and `invoice_notification_mode` (`sms|whatsapp`).
- **Sales Creation (`POST /sales`):** Stock-backed sale that can optionally auto-create a warrant (`create_warrant: boolean`, `warranty_days >= 0`). Each row (`SaleItemInput`) uses `anyOf` requiring at least one of `stock_product_id`, `product_name`, or `barcode`.
- **Single-Location `store_id` Constraint:** `WarrantCreateRequest.store_id` and `SaleCreateRequest.store_id` allow `integer | null`, whereas `StockReceiptCreateRequest.store_id` and `InvoiceCreateRequest.store_id` **require** `integer >= 1`. Because `Context.active_store_id` can be `null` (single-location merchants), this discrepancy requires backend clarification.

---

## 8. Complete Relevant Schema/Data Model Findings

All **24** schemas in `components.schemas` (verified in live OpenAPI YAML lines `549–789` and video `13:33–17:18`):

| # | Schema Name | Required Fields | Properties, Types, Constraints & Composition | Mobile Relevance & Limitations |
|---|---|---|---|---|
| 1 | `SuccessEnvelope` | `success`, `data`, `meta` | `success: boolean (const: true)`, `data: {}` (any), `meta: $ref ResponseMeta` | Standard response wrapper; already implemented in `api_envelopes.dart`. |
| 2 | `ErrorEnvelope` | `success`, `error`, `meta` | `success: boolean (const: false)`, `error: $ref ApiError`, `meta: $ref ResponseMeta` | Standard error wrapper; already implemented in `api_envelopes.dart`. |
| 3 | `ResponseMeta` | `request_id` | `request_id: string (^[0-9a-f]{32}$)`, `server_time: string (date-time, opt)` | Live video `401` confirmed `server_time` may be omitted on errors. |
| 4 | `ApiError` | `code`, `message` | `code: string (example: "validation_failed")`, `message: string`, `fields: object (map<string, string[]>)` | **Gap:** Full `error.code` catalog is not enumerated (live video confirmed `"invalid_token"`). |
| 5 | `Health` | `service`, `version`, `database` | `service: const "ewarrant-mobile-api"`, `version: const "v1"`, `database: const "reachable"` | Public liveness check (`HealthData` exists in `api_envelopes.dart`). |
| 6 | `TokenData` | `access_token`, `refresh_token`, `expires_at` | `access_token: string (writeOnly)`, `refresh_token: string (writeOnly)`, `expires_at: string (date-time)` | Opaque tokens (15-min access TTL; rotating refresh token). |
| 7 | `AuthData` | *(via `allOf`)* | `allOf: [TokenData, Context]` | Returned by `POST /auth/login`; parsed by `AuthData.fromJson`. |
| 8 | `Context` | *(none required)* | `user: object (additionalProperties: true)`, `business: object (additionalProperties: true)`, `permissions: string[]`, `stores: Store[]`, `active_store_id: oneOf [integer, null]`, `additionalProperties: true` | **Major Gap:** `user`, `business`, and `permissions[]` keys are completely untyped in OpenAPI. |
| 9 | `Store` | *(none required)* | `id: integer`, `name: string`, `additionalProperties: true` | **Gap:** Logo URL, address, phone, or `use_store_branding` fields are not documented. |
| 10 | `Dashboard` | `warrant_count`, `total_sales`, `stock_value`, `sms_credits`, `document_credits`, `whatsapp_credits` | `warrant_count: int >=0`, `total_sales: num`, `stock_value: num`, `sms_credits: num`, `document_credits: num`, `whatsapp_credits: num`, plus opt `trial_active: bool`, `stock_subscription_active: bool`, `stock_dashboard_access: bool`, `stock_access_model: string` | Fully typed KPI & stock-entitlement contract ready for native Owner/Cashier dashboard. |
| 11 | `CreditBalances` | `sms`, `warrant`, `whatsapp` | `sms: number`, `warrant: number`, `whatsapp: number` | Fully typed credit balance widget contract. |
| 12 | `ListData` | `items`, `pagination` | `items: array<object (additionalProperties: true)>`, `pagination: $ref Pagination`, `additionalProperties: true` | **Major Gap:** Every list item schema across all 13 list/suggestion endpoints is untyped! |
| 13 | `Pagination` | *(none required)* | `page: int >=1`, `per_page: int >=1`, `total: int >=0`, `total_pages: int >=0` | Already implemented as `PaginationMeta` in `api_envelopes.dart`. |
| 14 | `LoginRequest` | `phone`, `password` | `phone: string`, `password: string (password, minLength 6, writeOnly)`, `device_id: string (<=191)`, `platform: enum [android, ios, web, unknown]`, `app_version: string (<=32)`, `os_version: string (<=64)`, `device_name: string (<=191)` | Implemented in `LoginRequest` (`auth_models.dart`). |
| 15 | `RefreshRequest` | `refresh_token` | `refresh_token: string (writeOnly)` | Implemented in `RefreshRequest` (`auth_models.dart`). |
| 16 | `StoreContextRequest` | `store_id` | `store_id: oneOf [integer (>=1), string (const: "all"), null]` | Ready for future store switcher (`PUT /context/store`). |
| 17 | `WebSessionRequest` | `module` | `module: string` (40-value enum: `dashboard`, `warrants`, `view-warrant`, `create-warrant`, `customers`, `sales`, `stock-dashboard`, `stock`, `stock-receipts`, `stock-take`, `stock-transfers`, `stock-transfer-history`, `stock-reports`, `invoices`, `create-invoice`, `purchases`, `pre-purchases`, `pending-sales`, `returns`, `expenses`, `other-income`, `finance`, `reports`, `sms`, `sms-templates`, `sms-logs`, `google-contacts`, `credits`, `subscriptions`, `stores`, `cashiers`, `public-profile`, `profile`, `warranty-terms`, `warrant-periods`, `support`, `activity`, `reviews`, `sender-id`, `whatsapp`), `resource: string (uuid, opt — "Required only for `view-warrant`")` | **Gap:** Response payload shape of `POST /auth/web-session` is untyped (`SuccessResponse`). |
| 18 | `PushTokenRequest` | `token` | `token: string (writeOnly)`, `enabled: boolean (default: true)` | Ready for future FCM push registration. |
| 19 | `WarrantCreateRequest` | `customer_name`, `phone`, `warranty_days`, `rows` | `store_id: int\|null`, `customer_type: enum [individual, business] (default: individual)`, `customer_name`, `phone`, `region`, `gender: enum [male, female, ""]`, `existing_customer: bool`, `record_as_sale: bool`, `note`, `warranty_days: int >=1`, `terms_html`, `notification_mode: enum [sms, sms_whatsapp, whatsapp]`, `create_invoice_document: bool`, `invoice_document_type: enum [invoice, receipt, proforma]`, `invoice_notification_mode: enum [sms, whatsapp]`, `rows: WarrantItemInput[] (minItems: 1)` | Well-typed request contract; response `data` is untyped. |
| 20 | `WarrantItemInput` | `product_name` | `product_name: string`, `unit_price: num >=0`, `purchase_price: num >=0`, `serial_number: string`, `stock_product_id: int >=0` | Used inside `WarrantCreateRequest.rows`. |
| 21 | `SaleCreateRequest` | `rows` | `store_id: int\|null`, `customer_name`, `phone`, `payment_mode: string (default: "cash")`, `create_warrant: bool`, `warranty_days: int >=0`, `rows: SaleItemInput[] (minItems: 1)` | Well-typed request contract; `payment_mode` has no enum values listed. |
| 22 | `SaleItemInput` | *(via `anyOf`)* | `stock_product_id: int >=1`, `product_name`, `barcode`, `quantity: int >=1 (default: 1)`, `serial`; `anyOf: [required [stock_product_id], required [product_name], required [barcode]]` | Used inside `SaleCreateRequest.rows`. |
| 23 | `StockReceiptCreateRequest` | `store_id`, `rows` | `store_id: int >=1`, `rows: object[] (minItems: 1, req [product_name, quantity >=1], opt [unit_price >=0, selling_price >=0, barcode])` | Inline row schema; response `data` untyped. |
| 24 | `InvoiceCreateRequest` | `store_id`, `customer_name`, `rows` | `store_id: int >=1`, `document_type: enum [invoice, receipt, proforma] (default: invoice)`, `customer_name`, `phone`, `notification_mode: enum [sms, whatsapp] (default: sms)`, `rows: object[] (minItems: 1, req [product_name, quantity >=1, unit_price >=0], opt [description])` | Inline row schema; response `data` untyped. |

---

## 9. Authentication and Session Audit

### 9.1 Documented Authentication Lifecycle (`OpenAPI v1.0.0`)
1. **Login (`POST /auth/login`):** Public (`security: []`), optional `X-App-Variant` (`ewarrant` \| `sasiws`). Accepts `phone`, `password` (`minLength: 6`), and optional device metadata (`device_id`, `platform`, `app_version`, `os_version`, `device_name`). Returns `AuthData` (`access_token`, `refresh_token`, `expires_at`, plus `Context`). Rate-limited (`429` + `Retry-After`).
2. **Authenticated Requests:** Global `bearerAuth` (`Authorization: Bearer <access_token>`). Access tokens expire after **15 minutes** and are documented as `bearerFormat: eWarrant access token` (opaque — must **not** be decoded as JWTs).
3. **Refresh Rotation (`POST /auth/refresh`):** Public (`security: []`). Accepts `{ "refresh_token": "..." }`. **Rotates the refresh token on every successful refresh** and returns `TokenData` (`access_token`, `refresh_token`, `expires_at`). Refresh token TTL is **not documented**.
4. **Context & Identity (`GET /me`, `GET /context`, `PUT /context/store`):** Authenticated endpoints returning `Context` (`user`, `business`, `permissions`, `stores`, `active_store_id`). Differences between `/me` and `/context`, if any, are **not specified** in OpenAPI (both return `ContextResponse`).
5. **Logout (`POST /auth/logout`):** Authenticated (`bearerAuth`), empty body. Revokes the current device session.
6. **Web Session Handoff (`POST /auth/web-session`):** Authenticated (`bearerAuth`). Issues a **two-minute, single-use** browser handoff for one of 40 web modules (`resource` UUID required only for `view-warrant`). Unlike native Bearer API calls, this bridges into the legacy PHP web session.

### 9.2 Audit Against Existing Flutter Implementation (`ewa/`)

Inspected files: `auth_repository.dart`, `auth_controller.dart`, `auth_token_refresher.dart`, `dio_client.dart`, `endpoint_policy.dart`, `auth_models.dart`, `secure_storage_service.dart`, `app_router.dart`, `app_config.dart`, `core_providers.dart`, `authenticated_context_summary.dart`, and all `test/core/*` suites (`97` passing tests as of `42bef03`).

| Audit Dimension | Status | Evidence in Code |
|---|---|---|
| **1. Correctly Implemented** | Complete & Hardened | - `POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout`, `GET /context`, `GET /me` (`ApiAuthRepository`, `DioAuthRefreshExecutor`, `DioAuthLogoutExecutor`).<br>- Single-flight serialized refresh rotation (`AuthTokenRefresher.refreshSerialized()`), monotonic `sessionGeneration`, fail-closed `InMemorySessionState` (`uninitialized`, `restoring`, `active`, `invalidated`) (`S07`, `S09`, `S10`).<br>- Origin/`/api/v1` enforcement, `followRedirects: false`, `maxRedirects: 0`, `X-App-Variant` strictly scoped to `POST /auth/login`, UUID `Idempotency-Key` enforcement on the 4 mutations (`EndpointPolicy`, `ApiClient`).<br>- Encrypted Android Keystore token & `device_id` storage (`FlutterSecureStorageAdapter`), atomic token replacement, opaque token handling (no JWT decoding).<br>- Fail-closed `GoRouter` guards separating Owner (`ownerDashboard`) and Cashier (`cashierDashboard`). |
| **2. Partially Implemented** | Minor Gaps | - `LoginRequest` in `AuthController.submitLoginAttempt()` hardcodes `appVersion: '1.0.0'` instead of reading build version dynamically, and omits `deviceName` (both optional in OpenAPI).<br>- Live verification: Owner session restoration with `role: "owner"` was visually verified on Pixel 7a (`TASK_006A_R3_REPORT.md` §11), whereas Cashier live login/refresh/logout has **not** yet been recorded as live-verified. |
| **3. Not Implemented** | Pending Future Tasks | - `POST /auth/web-session` client/repository/Custom Tabs handoff.<br>- `PUT /context/store` store switching.<br>- Registration and Forgot Password flows (absent from OpenAPI v1; web-only). |
| **4. App Assumptions Not Confirmed by OpenAPI** | Needs Backend Confirmation | - `AuthController._resolveRole()` assumes role lives at `Context.user['role']` with values `'business_owner'`, `'owner'`, or `'cashier'` (verified live for `'owner'`; still unverified in OpenAPI for `'cashier'`).<br>- `AuthenticatedContextSummary` reads `user['name'] ?? user['full_name']` and `business['name']` (untyped in OpenAPI).<br>- `StoreSummary.fromJson` requires `id > 0` and non-empty `name`; `UserContext.fromJson` requires `active_store_id > 0` when non-null (stricter than OpenAPI's bare `integer`). |
| **5. Security Controls That Must NOT Be Weakened** | Mandatory Invariants | - Never make `ApiClient.tokenRefresher` nullable again (`S09`).<br>- Never auto-promote `uninitialized`/`restoring` to `active` inside `_executeRefresh()` (`S10`).<br>- Never enable `followRedirects: true` or weaken `EndpointPolicy.validateRequestDestination` / `validateRedirectLocation` (`S-01`, `S-05`).<br>- Never send `Authorization` on `/health`, `/auth/login`, `/auth/refresh` or `X-App-Variant` on non-login endpoints.<br>- Never allow `POST /auth/logout` or non-idempotent mutations to auto-retry after `401` refresh.<br>- Preserve `AppLogger` PII/token redaction. |
| **6. Must Be Confirmed by Backend/Client** | Action Required | - Exact `Context.user`, `Context.business`, `Context.permissions[]` schema keys for both Owner and Cashier.<br>- Refresh token TTL and reuse-detection behavior.<br>- `POST /auth/web-session` exact JSON response fields and whether Cashiers may use it.<br>- Exact `error.code` catalog across `401`, `403`, `409`, `422`, `429`. |

---

## 10. Role and Permission Findings

- **Verified (OpenAPI):** `Context.permissions` is `array<string>`, and `GET /dashboard` plus `StoreIdQuery` state *"An allowed store ID, or `all` where the authenticated role permits all-store scope."* Ten endpoints explicitly document `403 Forbidden` (*"Authenticated account lacks the required permission or store access"*).
- **Undocumented in OpenAPI:**
  - Zero role names (`owner`, `business_owner`, `cashier`, etc.) are declared anywhere in `ewarrant-openapi.yaml`.
  - Zero permission key strings are enumerated in `ewarrant-openapi.yaml` (unlike the 23 cashier permission switches observed in the web reference).
  - Buying-price / profit redaction rules for cashiers on `GET /warrants`, `GET /sales`, `GET /stock/products`, and `GET /dashboard` are not documented.
- **Verified (App + Live Owner Restoration):** `AuthController._resolveRole()` fail-closedly accepts only `Context.user['role']` in `{'business_owner', 'owner', 'cashier'}` (`TASK_006A_R1_REPORT.md` §S08). Live Owner restoration (`TASK_006A_R3_REPORT.md` §11) confirmed `'owner'`; Cashier exact `role` string and `permissions[]` payload require live read-only smoke verification or backend confirmation.

---

## 11. QR and Warranty Verification Capabilities

### Verification of Existing QR URL Structure
- **Reference Web & PDF Evidence (`../ewa-reference/verify.php`, `router.php`, `warranty_10860_20261111.pdf`):**
  - Existing printed/PDF warranty certificates embed a QR code pointing to `https://ewarrant.co.tz/{hash_code}` — specifically an **8-character lowercase hexadecimal `hash_code`** (e.g., `https://ewarrant.co.tz/8556c3f4` in `warranty_10860_20261111.pdf`).
  - `router.php` routes `/^[a-fA-F0-9]{8}$/` and `/^warrant-[0-9]+$/` (plus `/verify?code=...`) to `verify.php`, which renders a **public, unauthenticated HTML webpage**.
- **Production OpenAPI v1 Support:** **Not documented in `/api/v1`.** The OpenAPI specification contains zero references to `hash_code`, `/verify`, or QR codes.

### Direct Evidence-Based Answers to the 10 Required Questions

| # | Question | Evidence-Based Answer |
|---|---|---|
| 1 | **Is there an API endpoint that accepts a warranty hash code?** | **No — Undocumented / Absent.** None of the 31 operations in `https://ewarrant.co.tz/api/v1/openapi` accept a `hash_code` path or query parameter. |
| 2 | **Is it public or authenticated?** | **N/A (endpoint absent).** The only public endpoints in `/api/v1` are `GET /health`, `POST /auth/login`, and `POST /auth/refresh`. The existing `https://ewarrant.co.tz/{hash_code}` route is a public HTML webpage (`verify.php`), not an API endpoint. |
| 3 | **What request parameters does it require?** | **Not specified in API documentation** (no such endpoint exists in OpenAPI v1). |
| 4 | **What response does it return?** | **Not specified in API documentation** (no such endpoint exists in OpenAPI v1). |
| 5 | **Does it return complete warranty information or only verification status?** | **Not specified in API documentation.** (The legacy HTML page `verify.php` displays full certificate fields — business, status, cert no., product, price, qty, serial/IMEI, customer, phone, region, issue/expiry dates, period, QR, terms — but no JSON equivalent is documented in `/api/v1`.) |
| 6 | **Is there a separate endpoint for retrieving warranty details?** | **No native JSON detail endpoint exists.** OpenAPI v1 has only `GET /warrants` (paginated list, untyped items), `GET /warrants/form-options`, and `POST /warrants`. There is **no** `GET /warrants/{id}` or `GET /warrants/{uuid}`. The only single-warrant mechanism is `POST /auth/web-session` with `module: "view-warrant"` and `resource: "<uuid>"` (authenticated 2-minute browser handoff). |
| 7 | **Can the API provide the existing warranty webpage's data to a native Android application?** | **Not natively via documented `/api/v1` JSON endpoints.** `GET /warrants?search=<query>` is authenticated and returns untyped list items (whether `hash_code`, `uuid`, `terms_html`, or full detail fields are included is undocumented). Unauthenticated users scanning a QR code have no `/api/v1` endpoint to fetch certificate JSON. |
| 8 | **Is there an endpoint for QR generation?** | **No — Undocumented / Absent.** (Web `verify.php` used third-party `api.qrserver.com/v1/create-qr-code`; mobile apps should generate QR locally from the verified URL once returned by the backend.) |
| 9 | **Is there an endpoint for QR verification?** | **No — Undocumented / Absent.** |
| 10 | **Does the documented API expose enough information to implement Android App Links and preserve the existing website fallback?** | **No — Blocked by two gaps:** (1) No public JSON verification endpoint exists for `https://ewarrant.co.tz/{hash_code}` (so an App Link intercepting that URL would still have to load the webpage or fail without backend JSON support), and (2) Android App Links require a finalized production `applicationId` (currently provisional `com.example.ewarrant_mobile`) and server hosting of `https://ewarrant.co.tz/.well-known/assetlinks.json` with the release SHA-256 signing fingerprint. |

---

## 12. Warranty Details and PDF Capabilities

### Inspection of OpenAPI v1 & Sample PDF (`../ewa-reference/warranty_10860_20261111.pdf`)
- **Sample PDF Verified Contents (`10,727` bytes, 1 page):** Navy `#1E3675` header with Gold `#F8D800` accent (`CdeWilliam`, `0617065852`, `ACTIVE` pill, `WARRANTY CERTIFICATE`, `Certificate No. #10860`), Product (`Kisu`, `5 TZS`), Qty (`1`), Serial/IMEI (`1254`) with 1D barcode, Customer (`Willy`), Phone (`0746525852`), Region (`Dar es Salaam`), Gender (`Male`), Issue Date (`11 Nov, 2026`), Expiry Date (`18 Nov, 2026`), Period (`7 Days`), Terms link (`https://ewarrant.co.tz/8556c3f4`), Navy QR band (`SCAN QR TO VERIFY WARRANTY`), Gold footer bar.
- **OpenAPI v1 PDF / Document Assessment:**

| Backend Capability | Documented in OpenAPI v1? | Evidence |
|---|---|---|
| 1. Generates warranty PDFs | **Not specified in API documentation** | No PDF generation endpoint; `POST /warrants` returns untyped `SuccessResponse`. |
| 2. Stores generated PDFs | **Not specified in API documentation** | No storage/document metadata schema exists. |
| 3. Exposes endpoint for downloading an existing PDF | **No** | Zero `application/pdf` or binary endpoints in all 31 operations. |
| 4. Returns a PDF URL | **Not specified in API documentation** | `ListData.items` and `POST /warrants` `SuccessResponse.data` are untyped (`{}` / `additionalProperties: true`). |
| 5. Returns warranty information required to generate a PDF locally | **Unconfirmed / Insufficiently documented** | `GET /warrants` items are untyped; no `GET /warrants/{id}` exists; `Context.business` has no documented `logo_url`/`phone`. |
| 6. Documents file authorization / access restrictions | **No** | Zero file download/upload routes exist in OpenAPI v1. |

### Viable Implementation Approaches Supported by Evidence
1. **Download an existing server-generated PDF:** **Not currently supported** by OpenAPI v1 (no endpoint or signed URL contract documented).
2. **Retrieve warranty data and generate a PDF locally:** **Blocked** until backend confirms the exact JSON fields returned by `GET /warrants` (or adds `GET /warrants/{id}`) including `warrant_no`, `hash_code`, `verify_url`, `serial_number`, `issue_date`, `expiry_date`, `period_days`, `status`, `terms_html`, and `business` details.
3. **Use a web-session (`POST /auth/web-session` with `module: "view-warrant"`, `resource: "<uuid>"`) or existing website route:** **Partially supported** as a temporary authenticated browser handoff, provided backend confirms the `POST /auth/web-session` response payload and that `GET /warrants` returns each warrant's `uuid`. However, this does **not** deliver native Android PDF download/share (`share_plus` / `FileProvider`).
4. **Request additional backend API support (Recommended):** Request (a) a typed `GET /warrants/{id}` (or documented `GET /warrants` item schema), (b) a server PDF endpoint `GET /warrants/{id}/pdf` (`application/pdf`, `bearerAuth`) or signed PDF URL, and (c) a public `GET /public/warrants/{hash_code}` verification JSON endpoint.

---

## 13. File, Image and Merchant Logo Capabilities

- **File Uploads (`multipart/form-data`):** **0** endpoints in OpenAPI v1.
- **File / Image Downloads:** **0** endpoints in OpenAPI v1.
- **Merchant / Store Logos:** Neither `Context.business` nor `Store` documents a `logo_url` or `logo_path` field (both use `additionalProperties: true`). Web reference (`TASK_006A_R3_REPORT.md` §3) showed logo upload controls in web `/pages/business/profile` and `/pages/business/stores` (128×128 PNG thumbnails under `/assets/img/logo_<id>_<timestamp>_128.png`), and `profile` / `stores` exist in `POST /auth/web-session` module enum — meaning logo management is currently **web-handoff only**.
- **Mobile Impact:** Continue rendering a branded monogram/storefront fallback until the backend confirms whether `Context.business` or `Store` includes an authoritative HTTPS `logo_url` at runtime.

---

## 14. Existing Flutter Integration Mapping

Comparison of all **31** documented `/api/v1` operations against `ewa/lib/**`, `ewa/test/**`, and `ewa/docs/**` (`HEAD 42bef03`):

| API operation/capability | Documented in backend | Current app status | Evidence in code | Gap/next action |
|---|---|---|---|---|
| `GET /health` | Yes (`Service`) | **Partially implemented** | `HealthData` in `lib/shared/models/api_envelopes.dart`; public rule in `EndpointPolicy.resolve` | No repository method or health-check caller wired yet. |
| `POST /auth/login` | Yes (`Authentication`) | **Implemented but not live-verified** *(Owner session observed restored in R3; full live login + Cashier login not both logged)* | `ApiAuthRepository.login`, `AuthController.submitLoginAttempt`, `LoginScreen`, `production_auth_006a_test.dart` | Complete read-only live Owner & Cashier login smoke test; read `appVersion` dynamically instead of hardcoded `'1.0.0'`. |
| `POST /auth/refresh` | Yes (`Authentication`) | **Implemented but not live-verified** | `AuthTokenRefresher.refreshSerialized`, `DioAuthRefreshExecutor`, `auth_hardening_and_policies_test.dart`, `mandatory_session_gate_006a_r2_test.dart` | Live-verify 15-min token expiry rotation on emulator/device. |
| `POST /auth/logout` | Yes (`Authentication`) | **Implemented but not live-verified** | `DioAuthLogoutExecutor`, `ApiAuthRepository.logoutRemote`, `AuthController.logout`, `security_review_005d_test.dart` | Live-verify remote revocation on Owner & Cashier accounts. |
| `POST /auth/web-session` | Yes (`Authentication`) | **Not implemented** | Policy defaults to auth + no-retry in `EndpointPolicy`; no DTO, repository, or Custom Tabs launcher | Request response payload schema from backend; implement if web-handoff modules are approved. |
| `GET /me` | Yes (`Context`) | **Implemented but not live-verified** | `ApiAuthRepository.fetchMe`, `AuthController.refreshSessionContext(useMeEndpoint: true)`, `AuthenticatedContextSummary` "Verify /me" button | Live-verify via "Verify /me" button on Owner & Cashier accounts. |
| `GET /context` | Yes (`Context`) | **Implemented and verified** *(Owner cold-start restore verified on Pixel 7a in `TASK_006A_R3_REPORT.md` §11; Cashier pending)* | `ApiAuthRepository.fetchContext`, `AuthController._restoreSession`, `AuthenticatedContextSummary` "Refresh /context" | Live-verify Cashier `Context` payload (`role`, `permissions[]`, `stores[]`). |
| `PUT /context/store` | Yes (`Context`) | **Intentionally deferred** *(explicitly excluded in `TASK_006A_REPORT.md` §4 & §7 to avoid mutating production store context)* | `lib/features/stores/.gitkeep` only | Implement store switcher UI/repo after staging or authorized write phase. |
| `GET /dashboard` | Yes (`Dashboard`) | **Not implemented** | `OwnerDashboardShell` / `CashierDashboardShell` currently show `AuthenticatedContextSummary` only | Ready to integrate next (fully typed `Dashboard` schema!). |
| `GET /warrants/form-options` | Yes (`Warrants`) | **Not implemented** | `lib/features/warrants/.gitkeep` | Needs sample response payload (untyped `SuccessResponse`). |
| `GET /warrants` | Yes (`Warrants`) | **Not implemented** | `lib/features/warrants/.gitkeep` | Needs sample item JSON (untyped `ListData.items`); safe read-only candidate for next phase. |
| `POST /warrants` | Yes (`Warrants`) | **Intentionally deferred** *(write disabled in `TASK_006A_REPORT.md` §4)* | `EndpointPolicy.idempotentMutationPaths` includes `'/warrants'` | Implement after staging environment + sample response payload confirmed. |
| `GET /customer-suggestions` | Yes (`Suggestions`) | **Not implemented** | None | Needed for native Warrant/Invoice/Sale creation forms. |
| `GET /product-suggestions` | Yes (`Suggestions`) | **Not implemented** | None | Needed for native Warrant/Sale/Invoice creation forms. |
| `GET /customers` | Yes (`Customers`) | **Not implemented** | `lib/features/customers/.gitkeep` | Needs sample item JSON (`ListData.items` untyped). |
| `GET /stock/products` | Yes (`Stock`) | **Not implemented** | `lib/features/inventory/.gitkeep` | Needs sample item JSON + cashier redaction confirmation. |
| `POST /stock/receipts` | Yes (`Stock`) | **Intentionally deferred** *(write disabled in `TASK_006A_REPORT.md` §4)* | `EndpointPolicy.idempotentMutationPaths` includes `'/stock/receipts'` | Clarify `store_id >= 1` for single-location merchants; implement in write phase. |
| `GET /sales` | Yes (`Sales`) | **Not implemented** | `lib/features/sales/.gitkeep` | Needs sample item JSON. |
| `POST /sales` | Yes (`Sales`) | **Intentionally deferred** *(write disabled in `TASK_006A_REPORT.md` §4)* | `EndpointPolicy.idempotentMutationPaths` includes `'/sales'` | Implement in write phase with staging. |
| `GET /invoices` | Yes (`Invoices`) | **Not implemented** | `lib/features/invoices/.gitkeep` | Needs sample item JSON. |
| `POST /invoices` | Yes (`Invoices`) | **Intentionally deferred** *(write disabled in `TASK_006A_REPORT.md` §4)* | `EndpointPolicy.idempotentMutationPaths` includes `'/invoices'` | Clarify `store_id >= 1` for single-location merchants; implement in write phase. |
| `GET /purchases` | Yes (`Purchases`) | **Not implemented** | None | Needs sample item JSON; confirm MVP vs Phase 2 priority. |
| `GET /returns` | Yes (`Returns`) | **Not implemented** | None | Needs sample item JSON; confirm MVP vs Phase 2 priority. |
| `GET /notifications` | Yes (`Notifications`) | **Not implemented** | `lib/features/notifications/.gitkeep` | Needs sample item JSON. |
| `POST /devices/push-token` | Yes (`Notifications`) | **Not implemented** | None | Requires FCM setup + confirmation of push scope. |
| `GET /credits/balances` | Yes (`Credits`) | **Not implemented** | `lib/features/credits/.gitkeep` | Fully typed `CreditBalances` schema — ready for read-only integration. |
| `GET /subscriptions/status` | Yes (`Subscriptions`) | **Not implemented** | None | Needs sample response payload (untyped `SuccessResponse`). |
| `GET /sms/campaigns` | Yes (`SMS`) | **Not implemented** | None | Needs sample item JSON; note missing `page`/`per_page` params in spec. |
| `GET /reports/warrants` | Yes (`Reports`) | **Not implemented** | `lib/features/reports/.gitkeep` | Needs sample response payload; note missing `store_id`/date filters in spec. |
| `GET /support/conversations` | Yes (`Support`) | **Not implemented** | None | Needs sample item JSON; read-only (reply requires `web-session`). |
| `GET /finance/entries` | Yes (`Finance`) | **Not implemented** | None | Needs sample item JSON; read-only (creating entries requires `web-session`). |

---

## 15. Previously Missed, Unverified, Deferred, or Undocumented Capabilities

Cross-referencing the earlier `2026-12-11` API audit (`ewa/docs/api-audit/*.md`) and `TASK_006A`–`R3` reports against this fresh video + live OpenAPI audit:

### 1. Previously Missed (Present in Live/Video Docs, Not Identified in Earlier Audit)
- **Live `401` Error Code `"invalid_token"` & Optional `meta.server_time` on Errors:** The `2026-12-11` audit did not observe live runtime responses because it could not open Swagger UI. The `2026-12-13` video (`01:46–01:55`, `12:35–12:48`) captured live `401` responses proving `error.code == "invalid_token"` and showing that `meta.server_time` is omitted on error responses.
- **Undocumented `401` Responses Across 21 Authenticated Endpoints:** The `2026-12-11` audit noted `bearerAuth` globally, but did not flag that 21 authenticated operations omit `'401'` from their per-operation `responses:` blocks — directly evidenced in video `12:36` where Swagger UI flags `GET /reports/warrants` `401` as **`Undocumented`**.
- **Production CORS Header Allowlist (`X-Request-Id` Excluded):** Captured in video `01:51–01:58` (`access-control-allow-headers: Authorization,Content-Type,Idempotency-Key,X-App-Variant`). Safe for native Android, but any future Flutter Web build sending `X-Request-Id` would fail CORS preflight unless added server-side.
- **Production Timezone Offset (`+03:00` EAT) & Server Stack (`LiteSpeed`, `HSTS`, `CSP`, `Cache-Control: no-store`):** Observed in video `00:28–00:38`.

### 2. Previously Identified but Not Fully Inspected
- **Live Cashier Authentication & Permissions Payload:** `TASK_006A_REPORT.md` through `R2` verified 97 automated mocked tests, and `R3` verified live Owner session restoration (`role: "owner"`), but live Cashier login, `/context`, `/me`, token refresh, and logout remain unverified.
- **`GET /health` Live Integration:** `HealthData` and `EndpointPolicy` exist in code, but no live health-check repository or UI diagnostic uses it.

### 3. Intentionally Deferred (Supported by Prior Task Decisions)
- **All 5 Production Data Mutations (`PUT /context/store`, `POST /warrants`, `POST /stock/receipts`, `POST /sales`, `POST /invoices`):** Explicitly deferred in `TASK_006A_REPORT.md` §4 & §7 pending staging/test environment and read-only safety boundaries.
- **Android Production `applicationId` & App Links (`assetlinks.json`):** Explicitly deferred in `TASK_006A_R3_REPORT.md` §4 & §12.

### 4. Implemented in the Backend but Not Integrated into the App
- **Fully Typed Read-Only Endpoints Ready Now:** `GET /dashboard` (`Dashboard` schema) and `GET /credits/balances` (`CreditBalances` schema).
- **Read-Only Endpoints Present in Backend (Untyped Items/Data):** `GET /warrants`, `GET /warrants/form-options`, `GET /customers`, `GET /customer-suggestions`, `GET /product-suggestions`, `GET /stock/products`, `GET /sales`, `GET /invoices`, `GET /purchases`, `GET /returns`, `GET /notifications`, `GET /subscriptions/status`, `GET /sms/campaigns`, `GET /reports/warrants`, `GET /support/conversations`, `GET /finance/entries`.
- **Hybrid & Push Endpoints Present in Backend:** `POST /auth/web-session` (40 modules), `POST /devices/push-token`.

### 5. Not Exposed Through the Documented API
- Public warranty verification by `hash_code` (`https://ewarrant.co.tz/{hash_code}` JSON equivalent).
- Single warranty detail (`GET /warrants/{id}`), edit, void/delete, and PDF/PNG certificate download.
- QR code generation/verification endpoints.
- Customer CRUD (`POST`/`PUT`/`DELETE /customers`), Invoice detail/payment update/PDF download.
- Cashier CRUD & permission management, Store CRUD & merge, Business profile/settings/terms/periods CRUD.
- File/image uploads (`multipart/form-data`) and merchant/store logo endpoints.
- Bulk SMS send/templates/logs/Sender ID, WhatsApp inbox, Support replies, Finance create, Stock transfers/stock-take/pre-purchases/pending-sales mutations.
- Registration (`POST /auth/register`), Forgot/Reset Password, and Selcom payment checkout/polling.

### 6. Ambiguous or Insufficiently Documented
- Untyped `Context.user`, `Context.business`, `Context.permissions[]`, `Store` extra fields, all 13 `ListData.items`, and 10 `SuccessResponse` payloads.
- Missing `page`/`per_page` parameters on `GET /sms/campaigns`, `GET /support/conversations`, `GET /finance/entries`.
- Missing `store_id` and date-range filters on `GET /reports/warrants` and `GET /dashboard`.
- `store_id >= 1` requirement on `POST /stock/receipts` and `POST /invoices` vs nullable `active_store_id`.
- `GET /me` vs `GET /context` functional distinction (identical schema in OpenAPI).
- `POST /warrants` documenting both `200` and `201` without explaining when each is returned.

### 7. Requires Client/Backend Confirmation
- See Section 16 below for the exact engineering questionnaire.

---

## 16. API Contract Gaps and Backend Questions

1. **QR & Public Verification:** Will the backend expose a public JSON endpoint (e.g., `GET /api/v1/public/warrants/{hash_code}`) for native QR verification, or should unauthenticated scans open `https://ewarrant.co.tz/{hash_code}` in Chrome Custom Tabs?
2. **Warrant Details & PDF Download:** Will the backend add `GET /api/v1/warrants/{id}` and `GET /api/v1/warrants/{id}/pdf` (or signed PDF URL), or should native mobile generate PDFs locally from confirmed `GET /warrants` JSON fields?
3. **Sample JSON Payloads for Untyped Schemas:** Please supply sanitized sample JSON responses for:
   - `Context` (`user`, `business`, `permissions[]`, `stores[]`) for both **Owner** and **Cashier**
   - `POST /auth/web-session` (exact handoff URL/token keys & whether Cashiers are permitted)
   - `GET /warrants`, `GET /warrants/form-options`, `POST /warrants`
   - `GET /customers`, `GET /stock/products`, `GET /sales`, `GET /invoices`, `GET /notifications`, `GET /subscriptions/status`, `GET /reports/warrants`
4. **Merchant/Store Logos:** Do `Context.business` or `Context.stores[]` currently return an HTTPS `logo_url` field in production?
5. **Single-Location `store_id`:** What `store_id` should a single-location merchant (`active_store_id: null`, `stores: []`) send to `POST /stock/receipts` and `POST /invoices` (which currently validate `store_id >= 1`)?
6. **Error Codes & Refresh TTL:** What is the refresh token TTL, and what exact `error.code` values distinguish `403` permission denial, store-scope denial, and subscription/credit exhaustion?
7. **Staging Environment & Android App Links:** Can a staging `/api/v1` base URL + test accounts be provisioned for write testing, and what is the finalized Android `applicationId` for `/.well-known/assetlinks.json`?

---

## 17. Security and Production Safety Observations

- **Audit Execution Safety:** Zero write requests were executed; zero Swagger `Try it out` operations were invoked by this audit; zero tokens, passwords, or private account credentials appear in this report.
- **Production Header Posture (Observed in Video `00:31–00:38`, `01:51–01:58`):** Strong baseline (`HSTS max-age=31536000`, `Cache-Control: no-store`, `X-Content-Type-Options: nosniff`, `X-Frame-Options: SAMEORIGIN`, `X-Request-Id`).
- **CSP Note:** Production CSP on `/api/v1` includes `script-src 'unsafe-inline'` and `style-src 'unsafe-inline'` (likely shared with web/Swagger UI); irrelevant to native Android JSON API calls, but worth noting if WebView/Custom Tabs are used.
- **Web-Session Handoff Security:** `POST /auth/web-session` produces a 2-minute, single-use authenticated browser handoff. When implemented, it must launch only in Android Custom Tabs (or hardened ephemeral browser), never log the handoff URL/token, and validate the target origin (`https://ewarrant.co.tz`).
- **App Security Posture:** All Task 005A–005D and 006A-R1/R2 controls (`S-01` through `S10`) remain intact and verified by `97` automated tests.

---

## 18. Recommendations for Upcoming Mobile Development Tasks

1. **Immediate Read-Only Task (`TASK 006B — Live Read-Only Dashboard, Credits & Warrants List Integration`):**
   - **Why first:** `GET /dashboard` and `GET /credits/balances` are the **only** two business endpoints with **fully typed, unambiguous OpenAPI schemas**, and `GET /warrants` is safe read-only. Integrating these delivers immediate real business value on both Owner and Cashier dashboards without mutating production data or waiting for new backend endpoints, while also allowing live capture of the real `GET /warrants` item JSON shape (needed for warranty details & PDF planning).
   - Simultaneously complete live read-only **Cashier** login/context/refresh/logout smoke verification on Pixel 7a.
2. **Backend Alignment Gate (Before QR App Links & PDF Tasks):**
   - Submit Section 16 questions to the backend/client team to confirm: (a) public QR verification endpoint vs Custom Tab fallback, (b) warrant detail & PDF download contract, (c) merchant `logo_url` field, and (d) finalized `applicationId` + `assetlinks.json`.
3. **Subsequent Tasks (In Order):**
   - **Task 006C — Web-Session Handoff Service & Read-Only Lists (`Customers`, `Stock`, `Sales`, `Invoices`, `Notifications`):** After confirming `POST /auth/web-session` response shape and list item schemas.
   - **Task 006D — QR Scanner, Verification & Android App Links:** After backend confirms public verification JSON vs web fallback and finalized `applicationId`.
   - **Task 006E — Warranty Detail View, PDF Download/Generation & Native Share:** After backend confirms detail/PDF contract and merchant logo URL.
   - **Task 007 — Idempotent Write Workflows (`POST /warrants`, `/sales`, `/invoices`, `/stock/receipts`, `PUT /context/store`):** Only after a staging environment or explicitly authorized test tenant is provisioned.

---

## 19. Final Conclusion

The full 17-minute 18-second production documentation recording (`20261213-0804-30.3105581.mp4`) and live production OpenAPI specification (`https://ewarrant.co.tz/api/v1/openapi`, `v1.0.0`, OpenAPI `3.1.0`) establish a clean, security-conscious **31-operation** mobile API with strong authentication/idempotency primitives, supplemented by a 40-module `POST /auth/web-session` browser handoff.

However, the documented `/api/v1` contract does **not** yet expose native endpoints for **QR/hash warranty verification**, **single warranty detail retrieval**, **warranty PDF download/generation**, or **merchant/store logo retrieval/upload**, and leaves `Context.user`/`business`/`permissions[]`, all 13 `ListData.items`, and 10 `SuccessResponse` payloads untyped. Proceeding directly into native read-only **Dashboard + Credits + Warrants List** integration (`GET /dashboard`, `GET /credits/balances`, `GET /warrants`) alongside live Cashier read-only verification — while resolving the QR/PDF/schema questions in Section 16 with the backend team — is the most technically sound and production-safe path forward.

---

## 20. Evidence and Source References

- **Live Production OpenAPI:** `https://ewarrant.co.tz/api/v1/openapi` (retrieved `2026-12-14T09:08:42+03:00`, `29,506` bytes, SHA-256 `F02F2A95ADAA96B0ACF47429CDB47CDFDB5FD85870B4D2CE26D7C8941F9061CA`)
- **Live Production Swagger UI:** `https://ewarrant.co.tz/api/v1/docs` (retrieved `2026-12-14T09:08:42+03:00`, `3,272` bytes)
- **Audited Screen Recording:** `../ewa-reference/screens/20261213-0804-30.3105581.mp4` (`00:17:18.21`, `1918×958`, `30 fps`, reviewed `00:00–17:18.21`)
- **Local OpenAPI Copy:** `../ewa-reference/ewarrant-openapi.yaml` (`29,506` bytes, identical SHA-256)
- **Reference Web & PDF Artifacts:** `../ewa-reference/verify.php`, `../ewa-reference/router.php`, `../ewa-reference/warranty_10860_20261111.pdf`
- **Flutter Codebase (`feature/flutter-foundation`, `HEAD 42bef03`):**
  - `lib/core/network/endpoint_policy.dart`, `dio_client.dart`, `auth_token_refresher.dart`
  - `lib/core/config/app_config.dart`, `core_providers.dart`
  - `lib/core/security/secure_storage_service.dart`, `app_logger.dart`
  - `lib/core/routing/app_router.dart`
  - `lib/features/authentication/data/auth_repository.dart`, `domain/auth_models.dart`, `presentation/auth_controller.dart`
  - `lib/features/dashboard/presentation/authenticated_context_summary.dart`
  - `lib/shared/models/api_envelopes.dart`
- **Prior Reports:** `docs/api-audit/*.md`, `docs/task-reports/TASK_006A_REPORT.md`, `TASK_006A_R1_REPORT.md`, `TASK_006A_R2_REPORT.md`, `TASK_006A_R3_REPORT.md`
