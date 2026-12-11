# Complete Endpoint Inventory (`eWarrant Mobile API v1`)

**Base URL:** `https://ewarrant.co.tz/api/v1`  
**Source:** OpenAPI `3.1.0` (`ewarrant-openapi.yaml`, version `1.0.0`, inspected `2026-12-11`)  
**Total Operations:** **31** across **28** paths and **19** tags.

> [!NOTE]
> All authenticated endpoints inherit root `security: [bearerAuth: []]` (`Authorization: Bearer <access_token>`), even where `401` is not explicitly listed in a path's `responses` map. Pagination (`ListData` + `Pagination`) and error envelope (`ErrorEnvelope`) formats are detailed in [request-response-schemas.md](./request-response-schemas.md). No file upload (`multipart/form-data`) or binary file download (`PDF`/`PNG`/`CSV`) endpoints are documented in `/api/v1`.

---

## 1. Master Endpoint Table (All 31 Documented Operations)

| # | Tag / Module | Method | Exact Path | `operationId` | Purpose | Auth Required | Parameters / Headers | Request Body Schema | Documented Responses | Pagination | File I/O | Role / Scope Notes |
|:-:|:---|:---|:---|:---|:---|:-:|:---|:---|:---|:-:|:---:|:---|
| 1 | `Service` | `GET` | `/health` | `getHealth` | Check API and database health | No (`security: []`) | None | None | `200` (`HealthResponse`) | No | No | Public |
| 2 | `Authentication` | `POST` | `/auth/login` | `login` | Sign in with phone number and password | No (`security: []`) | Header: `X-App-Variant` (opt, `ewarrant` \| `sasiws`) | `LoginRequest` (req) | `200` (`AuthResponse`), `401`, `422`, `429` (`Retry-After`) | No | No | Business Owner & Cashier (exact role values undocumented) |
| 3 | `Authentication` | `POST` | `/auth/refresh` | `refreshAccessToken` | Rotate refresh token and issue new access token | No (`security: []`) | None | `RefreshRequest` (req) | `200` (`TokenResponse`), `401` | No | No | Token-holder |
| 4 | `Authentication` | `POST` | `/auth/logout` | `logout` | Revoke the current device session | Yes (`bearerAuth`) | None | None | `200` (`SuccessResponse`), `401` | No | No | Authenticated device session |
| 5 | `Authentication` | `POST` | `/auth/web-session` | `createWebSession` | Create a 2-minute, single-use browser handoff | Yes (`bearerAuth`) | None | `WebSessionRequest` (req, 40-module `module` enum + opt `resource` UUID) | `200` (`SuccessResponse`), `401`, `422` | No | No | Authenticated user (response schema is generic `SuccessEnvelope`) |
| 6 | `Context` | `GET` | `/me` | `getMe` | Get the current authenticated context | Yes (`bearerAuth`) | None | None | `200` (`ContextResponse`), `401` | No | No | Returns `Context` (`user`, `business`, `permissions`, `stores`, `active_store_id`) |
| 7 | `Context` | `GET` | `/context` | `getContext` | Get user, business, permissions and allowed stores | Yes (`bearerAuth`) | None | None | `200` (`ContextResponse`), `401` | No | No | Same `ContextResponse` as `/me` |
| 8 | `Context` | `PUT` | `/context/store` | `updateActiveStore` | Change the active store for this device | Yes (`bearerAuth`) | None | `StoreContextRequest` (req: `store_id` int \| `"all"` \| `null`) | `200` (`ContextResponse`), `403`, `422` | No | No | `"all"` permitted only where role permits all-store scope |
| 9 | `Dashboard` | `GET` | `/dashboard` | `getDashboard` | Get store-scoped dashboard metrics and balances | Yes (`bearerAuth`) | Query: `store_id` (opt) | None | `200` (`DashboardResponse`), `401` | No | No | Store-scoped (`store_id` or `"all"` where permitted) |
| 10 | `Warrants` | `GET` | `/warrants/form-options` | `getWarrantFormOptions` | Get authoritative options for warrant creation | Yes (`bearerAuth`) | None | None | `200` (`SuccessResponse`), `403` | No | No | Exact `data` payload structure undocumented |
| 11 | `Warrants` | `GET` | `/warrants` | `listWarrants` | List accessible warrants | Yes (`bearerAuth`) | Query: `page`, `per_page`, `search`, `store_id` | None | `200` (`ListResponse`), `403` | Yes (`Pagination`) | No | Permission/store-scoped (`403` documented) |
| 12 | `Warrants` | `POST` | `/warrants` | `createWarrant` | Create a warrant using existing web domain rules | Yes (`bearerAuth`) | Header: `Idempotency-Key` (req, UUID) | `WarrantCreateRequest` (req) | `200` (`SuccessResponse`), `201` (`SuccessResponse`), `409`, `422` | No | No | Permission/credit-gated (`403` implied by global rules) |
| 13 | `Suggestions` | `GET` | `/customer-suggestions` | `suggestCustomers` | Suggest customers from customer, invoice and warrant history | Yes (`bearerAuth`) | Query: `search` (req, min 2), `store_id` | None | `200` (`ListResponse`), `403` | Uses `ListResponse` (`page`/`per_page` not in params) | No | Permission/store-scoped |
| 14 | `Suggestions` | `GET` | `/product-suggestions` | `suggestProducts` | Suggest products from catalog or approved stock | Yes (`bearerAuth`) | Query: `search` (req, min 2), `store_id`, `stock_only` (bool, default `false`) | None | `200` (`ListResponse`), `403` | Uses `ListResponse` (`page`/`per_page` not in params) | No | Permission/store-scoped |
| 15 | `Customers` | `GET` | `/customers` | `listCustomers` | List business customers | Yes (`bearerAuth`) | Query: `page`, `per_page`, `search` | None | `200` (`ListResponse`), `403` | Yes (`Pagination`) | No | Read-only in v1; `403` documented |
| 16 | `Stock` | `GET` | `/stock/products` | `listStockProducts` | List approved stock products | Yes (`bearerAuth`) | Query: `page`, `per_page`, `search`, `store_id` | None | `200` (`ListResponse`), `403` | Yes (`Pagination`) | No | Stock access/permission gated (`403` documented) |
| 17 | `Stock` | `POST` | `/stock/receipts` | `createStockReceipt` | Add stock products or quantities | Yes (`bearerAuth`) | Header: `Idempotency-Key` (req, UUID) | `StockReceiptCreateRequest` (req) | `200` (`SuccessResponse`), `409`, `422` | No | No | Requires `store_id` (`>= 1`) |
| 18 | `Sales` | `GET` | `/sales` | `listSales` | List sales | Yes (`bearerAuth`) | Query: `page`, `per_page`, `search`, `store_id` | None | `200` (`ListResponse`) | Yes (`Pagination`) | No | Store-scoped; `401`/`403` omitted in path block |
| 19 | `Sales` | `POST` | `/sales` | `createSale` | Create a stock-backed sale | Yes (`bearerAuth`) | Header: `Idempotency-Key` (req, UUID) | `SaleCreateRequest` (req) | `200` (`SuccessResponse`), `409`, `422` | No | No | Stock-backed sale (optional `create_warrant`) |
| 20 | `Invoices` | `GET` | `/invoices` | `listInvoices` | List invoices, receipts and proformas | Yes (`bearerAuth`) | Query: `page`, `per_page`, `search`, `store_id` | None | `200` (`ListResponse`) | Yes (`Pagination`) | No | Covers `invoice`, `receipt`, `proforma` |
| 21 | `Invoices` | `POST` | `/invoices` | `createInvoice` | Create an invoice, receipt or proforma | Yes (`bearerAuth`) | Header: `Idempotency-Key` (req, UUID) | `InvoiceCreateRequest` (req) | `200` (`SuccessResponse`), `409`, `422` | No | No | Requires `store_id` (`>= 1`) |
| 22 | `Purchases` | `GET` | `/purchases` | `listPurchases` | List purchases | Yes (`bearerAuth`) | Query: `page`, `per_page`, `search`, `store_id` | None | `200` (`ListResponse`) | Yes (`Pagination`) | No | Read-only in v1; `401`/`403` omitted in path block |
| 23 | `Returns` | `GET` | `/returns` | `listReturns` | List returns | Yes (`bearerAuth`) | Query: `page`, `per_page`, `search`, `store_id` | None | `200` (`ListResponse`) | Yes (`Pagination`) | No | Read-only in v1; `401`/`403` omitted in path block |
| 24 | `Notifications` | `GET` | `/notifications` | `listNotifications` | List in-app notifications | Yes (`bearerAuth`) | Query: `page`, `per_page` | None | `200` (`ListResponse`) | Yes (`Pagination`) | No | Authenticated user |
| 25 | `Notifications` | `POST` | `/devices/push-token` | `registerPushToken` | Register or disable the current device push token | Yes (`bearerAuth`) | None | `PushTokenRequest` (req: `token`, opt `enabled`) | `200` (`SuccessResponse`), `422` | No | No | Current device session |
| 26 | `Credits` | `GET` | `/credits/balances` | `getCreditBalances` | Get SMS, document and WhatsApp credit balances | Yes (`bearerAuth`) | None | None | `200` (`CreditBalanceResponse`) | No | No | Returns `{ sms, warrant, whatsapp }` numbers |
| 27 | `Subscriptions` | `GET` | `/subscriptions/status` | `getSubscriptionStatus` | Get current business subscription and entitlements | Yes (`bearerAuth`) | None | None | `200` (`SuccessResponse`) | No | No | Exact `data` payload structure undocumented |
| 28 | `SMS` | `GET` | `/sms/campaigns` | `listSmsCampaigns` | List mobile-visible SMS campaigns | Yes (`bearerAuth`) | None | None | `200` (`ListResponse`), `403` | Uses `ListResponse` (`page`/`per_page` not in params) | No | Permission-gated (`403` documented) |
| 29 | `Reports` | `GET` | `/reports/warrants` | `getWarrantReport` | Get warrant counts by status | Yes (`bearerAuth`) | None | None | `200` (`SuccessResponse`), `403` | No | No | Permission-gated (`403` documented); `data` schema unspecified |
| 30 | `Support` | `GET` | `/support/conversations` | `listSupportConversations` | List recent support conversations | Yes (`bearerAuth`) | None | None | `200` (`ListResponse`) | Uses `ListResponse` (`page`/`per_page` not in params) | No | Read-only in v1 |
| 31 | `Finance` | `GET` | `/finance/entries` | `listFinanceEntries` | List recent expense and other-income entries | Yes (`bearerAuth`) | None | None | `200` (`ListResponse`), `403` | Uses `ListResponse` (`page`/`per_page` not in params) | No | Permission-gated (`403` documented) |

---

## 2. Parameter Definitions (`components.parameters`)

| Parameter Ref | Name | Location | Required | Type / Constraints | Notes |
|---|---|---|:---:|---|---|
| `AppVariantHeader` | `X-App-Variant` | `header` | No | `string`, enum `[ewarrant, sasiws]`, default `ewarrant` | Referenced only on `POST /auth/login`. |
| `IdempotencyKeyHeader` | `Idempotency-Key` | `header` | **Yes** | `string`, format `uuid` | Required on `POST /warrants`, `POST /stock/receipts`, `POST /sales`, `POST /invoices`. Reuse only when retrying the identical request body. |
| `PageQuery` | `page` | `query` | No | `integer`, min `1`, default `1` | Used on 8 `list*` GET endpoints. |
| `PerPageQuery` | `per_page` | `query` | No | `integer`, min `1`, max `100`, default `20` | Used on 8 `list*` GET endpoints. |
| `SearchQuery` | `search` | `query` | No | `string`, maxLength `191` | Optional search filter on 7 `list*` endpoints. |
| `SearchRequiredQuery` | `search` | `query` | **Yes** | `string`, minLength `2`, maxLength `191` | Required on `/customer-suggestions` and `/product-suggestions`. |
| `StoreIdQuery` | `store_id` | `query` | No | `integer (>= 1)` OR `string (const: "all")` | Used on `/dashboard`, `/warrants`, `/customer-suggestions`, `/product-suggestions`, `/stock/products`, `/sales`, `/invoices`, `/purchases`, `/returns`. |

---

## 3. Observations on Spec Completeness & Consistency

1. **Generic `SuccessResponse` & `ListResponse` Payloads:**  
   Five endpoints return `SuccessResponse` without a typed `data` schema (`POST /auth/web-session`, `GET /warrants/form-options`, `GET /subscriptions/status`, `GET /reports/warrants`, plus mutation `POST` endpoints), and all 13 list/suggestion endpoints use `ListResponse` (`items: object[]` with `additionalProperties: true`), leaving exact item field keys undocumented in the YAML.
2. **Inconsistent Per-Path Error Declarations:**  
   Global `bearerAuth` implies `401` on all authenticated routes, and the API description notes backend permission/entitlement enforcement (`403`), yet many path blocks (e.g., `/sales`, `/invoices`, `/purchases`, `/returns`, `/credits/balances`, `/subscriptions/status`, `/support/conversations`, `/devices/push-token`) do not explicitly list `401` or `403` under `responses`. Clients must handle `401`/`403`/`422`/`5xx` globally regardless of per-path annotations.
3. **Missing Query Filters on Key Endpoints:**  
   - `GET /dashboard` and `GET /reports/warrants` document **no date range parameters** (`date_filter`, `date_from`, `date_to`).
   - `GET /customers` documents **no `store_id`** parameter.
   - `GET /sms/campaigns`, `GET /support/conversations`, `GET /finance/entries` return `ListResponse` (`pagination` required) without documenting `page`/`per_page`/`search`/`store_id` parameters.
