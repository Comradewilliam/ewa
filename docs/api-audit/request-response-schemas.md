# Request & Response Schemas (`eWarrant Mobile API v1`)

**Source:** `eWarrant Mobile API v1.0.0` (`https://ewarrant.co.tz/api/v1/openapi`, OpenAPI `3.1.0`)

---

## 1. Global Envelopes & Metadata

### `SuccessEnvelope`
```json
{
  "success": true,
  "data": {},
  "meta": {
    "request_id": "0123456789abcdef0123456789abcdef",
    "server_time": "2026-12-11T14:00:00Z"
  }
}
```
- **Required fields:** `success` (`const: true`), `data`, `meta` (`ResponseMeta`).
- **`ResponseMeta`:** `request_id` (required, regex `^[0-9a-f]{32}$`), `server_time` (optional, `date-time`).

### `ErrorEnvelope`
```json
{
  "success": false,
  "error": {
    "code": "validation_failed",
    "message": "Human-readable message",
    "fields": {
      "phone": ["Validation error message"]
    }
  },
  "meta": {
    "request_id": "0123456789abcdef0123456789abcdef",
    "server_time": "2026-12-11T14:00:00Z"
  }
}
```
- **Required fields:** `success` (`const: false`), `error` (`ApiError`), `meta` (`ResponseMeta`).
- **`ApiError`:** `code` (required, string; example `validation_failed`), `message` (required, string), `fields` (optional, map of `string -> string[]`).

### `ListData` & `Pagination`
```json
{
  "items": [ { "...": "..." } ],
  "pagination": {
    "page": 1,
    "per_page": 20,
    "total": 42,
    "total_pages": 3
  }
}
```
- `ListData` requires `items` (`object[]`, `additionalProperties: true`) and `pagination`, and allows `additionalProperties: true`.
- `Pagination` properties (`page`, `per_page`, `total`, `total_pages`) are all `integer` (`>= 1` for page/per_page, `>= 0` for total/total_pages).

---

## 2. Response Schemas (`components.schemas` / `components.responses`)

| Schema | Required Fields | Properties & Types | Notes / Gaps |
|---|---|---|---|
| `Health` | `service`, `version`, `database` | `service` (`const: "ewarrant-mobile-api"`), `version` (`const: "v1"`), `database` (`const: "reachable"`) | Returned by `GET /health`. |
| `TokenData` | `access_token`, `refresh_token`, `expires_at` | `access_token` (`string`, `writeOnly`), `refresh_token` (`string`, `writeOnly`), `expires_at` (`date-time`) | Returned by `POST /auth/refresh`. |
| `AuthData` | *(allOf `TokenData` + `Context`)* | Combines token fields with `user`, `business`, `permissions`, `stores`, `active_store_id` | Returned by `POST /auth/login`. |
| `Context` | *(none required)* | `user` (`object`, `additionalProperties: true`), `business` (`object`, `additionalProperties: true`), `permissions` (`string[]`), `stores` (`Store[]`), `active_store_id` (`integer \| null`), `additionalProperties: true` | **Gap:** Inner `user`, `business`, and `permissions[]` keys are not enumerated. |
| `Store` | *(none required)* | `id` (`integer`), `name` (`string`), `additionalProperties: true` | Extra store fields undocumented. |
| `Dashboard` | `warrant_count`, `total_sales`, `stock_value`, `sms_credits`, `document_credits`, `whatsapp_credits` | Required metrics (`integer`/`number`) + optional `trial_active` (`bool`), `stock_subscription_active` (`bool`), `stock_dashboard_access` (`bool`), `stock_access_model` (`string`) | Returned by `GET /dashboard`. Note stock entitlement flags live here! |
| `CreditBalances` | `sms`, `warrant`, `whatsapp` | `sms` (`number`), `warrant` (`number`), `whatsapp` (`number`) | Returned by `GET /credits/balances`. |

---

## 3. Request Schemas (`components.schemas`)

| Schema | Required Fields | Properties & Constraints |
|---|---|---|
| `LoginRequest` | `phone`, `password` | `phone` (`string`), `password` (`string`, `format: password`, `minLength: 6`, `writeOnly`), `device_id` (`maxLength: 191`), `platform` (`android \| ios \| web \| unknown`), `app_version` (`maxLength: 32`), `os_version` (`maxLength: 64`), `device_name` (`maxLength: 191`). |
| `RefreshRequest` | `refresh_token` | `refresh_token` (`string`, `writeOnly`). |
| `StoreContextRequest` | `store_id` | `store_id`: `integer (>= 1)` \| `"all"` \| `null`. |
| `WebSessionRequest` | `module` | `module`: 40-value enum (`dashboard`, `warrants`, `view-warrant`, `create-warrant`, `customers`, `sales`, `stock-dashboard`, `stock`, `stock-receipts`, `stock-take`, `stock-transfers`, `stock-transfer-history`, `stock-reports`, `invoices`, `create-invoice`, `purchases`, `pre-purchases`, `pending-sales`, `returns`, `expenses`, `other-income`, `finance`, `reports`, `sms`, `sms-templates`, `sms-logs`, `google-contacts`, `credits`, `subscriptions`, `stores`, `cashiers`, `public-profile`, `profile`, `warranty-terms`, `warrant-periods`, `support`, `activity`, `reviews`, `sender-id`, `whatsapp`); `resource` (optional `uuid`, *"Required only for `view-warrant`"*). |
| `PushTokenRequest` | `token` | `token` (`string`, `writeOnly`), `enabled` (`boolean`, default `true`). |
| `WarrantCreateRequest` | `customer_name`, `phone`, `warranty_days`, `rows` | `store_id` (`int \| null`), `customer_type` (`individual \| business`, default `individual`), `customer_name`, `phone`, `region`, `gender` (`male \| female \| ""`), `existing_customer` (`bool`), `record_as_sale` (`bool`), `note`, `warranty_days` (`int >= 1`), `terms_html`, `notification_mode` (`sms \| sms_whatsapp \| whatsapp`), `create_invoice_document` (`bool`), `invoice_document_type` (`invoice \| receipt \| proforma`), `invoice_notification_mode` (`sms \| whatsapp`), `rows` (`WarrantItemInput[]`, `minItems: 1`). |
| `WarrantItemInput` | `product_name` | `product_name` (`string`), `unit_price` (`number >= 0`), `purchase_price` (`number >= 0`), `serial_number` (`string`), `stock_product_id` (`integer >= 0`). |
| `SaleCreateRequest` | `rows` | `store_id` (`int \| null`), `customer_name`, `phone`, `payment_mode` (`string`, default `cash`), `create_warrant` (`bool`), `warranty_days` (`int >= 0`), `rows` (`SaleItemInput[]`, `minItems: 1`). |
| `SaleItemInput` | *(anyOf `stock_product_id`, `product_name`, `barcode`)* | `stock_product_id` (`int >= 1`), `product_name`, `barcode`, `quantity` (`int >= 1`, default `1`), `serial`. |
| `StockReceiptCreateRequest` | `store_id`, `rows` | `store_id` (`int >= 1`), `rows` (`minItems: 1`, each requiring `product_name`, `quantity >= 1`, plus optional `unit_price >= 0`, `selling_price >= 0`, `barcode`). |
| `InvoiceCreateRequest` | `store_id`, `customer_name`, `rows` | `store_id` (`int >= 1`), `document_type` (`invoice \| receipt \| proforma`, default `invoice`), `customer_name`, `phone`, `notification_mode` (`sms \| whatsapp`, default `sms`), `rows` (`minItems: 1`, each requiring `product_name`, `quantity >= 1`, `unit_price >= 0`, plus optional `description`). |

---

## 4. Documented HTTP Status Codes

| Status | Meaning in Spec | Response Component |
|---|---|---|
| `200` | Success (read, update, or synchronous create) | Typed `*Response` or `SuccessResponse` / `ListResponse` |
| `201` | Created (`POST /warrants` documents both `200` and `201`) | `SuccessResponse` |
| `401` | Missing, invalid, expired, or revoked authentication | `Unauthorized` (`ErrorEnvelope`) |
| `403` | Authenticated account lacks required permission or store access | `Forbidden` (`ErrorEnvelope`) |
| `409` | `Idempotency-Key` reused with a different request body | `IdempotencyConflict` (`ErrorEnvelope`) |
| `422` | Request validation failed | `ValidationError` (`ErrorEnvelope` with optional `error.fields`) |
| `429` | Too many requests (includes `Retry-After` integer header) | `RateLimited` (`ErrorEnvelope`) |
