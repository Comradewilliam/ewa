# Verified Live Production Schema Contracts (`SCH-01`)

- **API Origin:** `https://ewarrant.co.tz/api/v1`
- **OpenAPI Reference:** `ewarrant-openapi.yaml` (`v1.0.0`, OpenAPI `3.1.0`)
- **Verification Basis:** Live read-only production inspection (`SCH-01` closure)
- **Privacy Guarantee:** All samples below are strictly sanitized (schema keys + types only; zero real customer names, phone numbers, tokens, or business secrets).

---

## 1. Critical Discrepancy: Unified List Envelope (`records` + `next_cursor`)

Although OpenAPI `v1.0.0` documents `ListData` as `{ items: [...], pagination: { page, per_page, total, total_pages } }`, live production endpoints consistently return:

```json
{
  "records": [ { "...": "..." } ],
  "total": 1,
  "next_cursor": null,
  "applied_filters": { "search": null }
}
```

### Affected Endpoints (Confirmed Live)
- `GET /warrants`
- `GET /customers`
- `GET /stock/products`
- `GET /sales`
- `GET /invoices`
- `GET /purchases`
- `GET /returns`
- `GET /notifications`
- `GET /sms/campaigns`
- `GET /support/conversations`
- `GET /finance/entries`
- `GET /customer-suggestions`
- `GET /product-suggestions`

### Client Parsing Requirement (`PaginatedListData<T>`)
- Read list items from `json['records'] ?? json['items']`.
- Preserve `next_cursor` (`String?`) and `applied_filters` (`Map<String, Object?>`).
- When `pagination` is omitted, synthesize `PaginationMeta` from `total`, requested `page`/`per_page`, and `hasMore = (next_cursor != null && next_cursor.isNotEmpty)`.
- On pagination load-more, send `cursor=<next_cursor>` when present, falling back to `page=<next_page>` when cursor is absent.

---

## 2. Single-Location Store Scope Constraint (`GET /context` & `store_id`)

- Single-location business accounts return `stores: []` and `active_store: null` (`active_store_id: null`).
- Passing `store_id: 1` (or any non-assigned store ID) on single-location accounts returns HTTP `422` (`invalid_store`).
- **Rule:** Strictly omit `store_id` query parameters whenever `activeStoreId == null`.

---

## 3. Endpoint-Specific Verified Live Contracts

### 3.1 `GET /api/v1/warrants` (Record Item Shape)
```json
{
  "id": 10046,
  "uuid": "9286e396-a04e-4801-9558-3f936e0ab5ff",
  "number": "8354c55a",
  "customer_name": "Sample Customer",
  "customer_phone": "07XXXXXXXX",
  "product_name": "Sample Product",
  "status": "active",
  "expires_at": "2026-11-18",
  "created_at": "2026-11-11 12:03:09"
}
```
- **Notes:**
  - Short verification hash code is returned in `number` (8-char hex).
  - Phone is returned in `customer_phone`.
  - Dates use `YYYY-MM-DD` (`expires_at`) and `YYYY-MM-DD HH:MM:SS` (`created_at`).
  - `uuid` is used as the `resource` parameter for `POST /auth/web-session` (`module: "view-warrant"`).

### 3.2 `GET /api/v1/warrants/form-options`
- Returns business warranty creation options including warranty periods, store options, notification channel defaults, and **`terms_html`** (HTML-formatted string; must be rendered safely or sanitized before display, never injected raw into unescaped HTML).

### 3.3 `POST /api/v1/auth/web-session`
- **Request:**
  ```json
  {
    "module": "view-warrant",
    "resource": "9286e396-a04e-4801-9558-3f936e0ab5ff"
  }
  ```
  (`resource` is required only for `view-warrant` and omitted for all other 39 module keys.)
- **Response (`data`):**
  ```json
  {
    "url": "https://ewarrant.co.tz/mobile-auth.php?code=<ONE_TIME_TOKEN>",
    "expires_in": 120
  }
  ```
- **Security Contract:**
  - Pin strictly to `https://ewarrant.co.tz/mobile-auth.php` with non-empty `code` query parameter.
  - Single-use, 120-second TTL — never cache, persist, or log `url` or `code`.
  - Launch strictly via Android Chrome Custom Tabs (`LaunchMode.inAppBrowserView`).

### 3.4 `GET /api/v1/customers`
- Uses the unified `records / total / next_cursor / applied_filters` envelope.
- Typical record keys: `id` (`int`), `name` (`string`), `phone` (`string`), optional `email`/`address`/`created_at`.

### 3.5 `GET /api/v1/subscriptions/status`
- Returns business entitlement and subscription flags (e.g., active subscription state, stock dashboard unlock state, package metadata). Parse booleans and optional strings defensively.

### 3.6 `GET /api/v1/reports/warrants`
- **Important Type Note:** Aggregate status counts may be returned as **stringified integers** (e.g., `"1"`, `"0"` instead of JSON `1`, `0`). Parsers must coerce numeric strings (`int.tryParse`) safely rather than assuming strict JSON integer types.

### 3.7 `GET /api/v1/support/conversations`
- Uses the unified `records / total / next_cursor / applied_filters` envelope containing conversation summaries (`id`, `subject`/preview, `status`, `updated_at`, unread indicators).
