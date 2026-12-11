# Missing & Incomplete API Capabilities (`eWarrant Mobile API v1`)

**Source:** `eWarrant Mobile API v1.0.0` (`https://ewarrant.co.tz/api/v1/openapi`)

This report catalogs every missing native endpoint, incomplete schema, and undocumented operational contract required for full Flutter mobile coverage.

---

## 1. Completely Missing Native Capabilities (Not in `/api/v1` or Web-Handoff Only)

| Capability | Needed For | Current State in `/api/v1` | Impact on Flutter App |
|---|---|---|---|
| **Public Warranty Verification & Public Review Submit** | Unauthenticated QR scan / hash lookup from Login screen & customer reviews | **Completely absent** (neither native REST nor `web-session`) | Cannot implement native JSON public certificate verification screen or native public review form without opening the web URL in a browser/Custom Tab or receiving a public `/api/v1` endpoint. |
| **Business Owner Registration & Forgot Password** | Unauthenticated onboarding & password recovery on Login screen | **Completely absent** | Users cannot register or reset passwords natively via `/api/v1`; must redirect to web `/register` & `/forgot-password` unless endpoints are added. |
| **Warrant Detail, Edit, Void/Delete & PDF/PNG Download** | Viewing single certificate, sharing PDF/PNG natively, editing/voiding | Only `list` and `create` exist; `view-warrant` is in `web-session` | Native Android `share_plus` PDF/PNG workflow is **blocked** unless binary/signed-URL endpoints are provided or `view-warrant` opens in browser. |
| **Customer Create / Edit / Detail / Import / Export** | CRM management (`+ Add customer`, customer profile, Google Contacts) | Only `GET /customers` & `GET /customer-suggestions` exist | Users cannot add or edit customers natively outside `POST /warrants` or `web-session`. |
| **Invoice / Document Detail, Payment Update & PDF Export** | Recording invoice payments & sharing invoice PDFs | Only `GET /invoices` & `POST /invoices` exist | Cannot mark partial/paid balances or share PDF invoices natively. |
| **Cashier CRUD & 23-Permission Management** | Owner managing staff accounts & toggling permissions | `cashiers` is in `web-session` only | Owner must use web handoff to create cashiers or update permissions. |
| **Store CRUD, Logo Upload & Store Merge** | Multi-branch setup & merging stores | `stores` is in `web-session` only | Owner must use web handoff to create/edit/merge stores. |
| **Bulk SMS Compose/Send, SMS Templates, SMS Logs & Sender ID** | Sending marketing campaigns, editing templates, viewing logs, requesting Sender ID | Only `GET /sms/campaigns` exists; `sms`, `sms-templates`, `sms-logs`, `sender-id` in `web-session` | Sending campaigns and managing templates/Sender ID are web-handoff only; legacy `GET /api/sms/logs` is not in `/api/v1`. |
| **WhatsApp Replies & Channel Details** | Viewing customer WhatsApp replies & template status | `whatsapp` is in `web-session` only (only balance is in `/credits/balances`) | WhatsApp inbox requires web handoff. |
| **Credits / Packages Selcom Checkout & Credit History** | Purchasing credits/subscriptions & viewing ledger | Read-only balances/status; `credits` & `subscriptions` in `web-session` | No native Selcom USSD initiation/polling endpoints in `/api/v1`; requires web handoff (and Google Play policy clearance). |
| **Unlocked Stock Sub-Modules (Full CRUD)** | Pre-purchase approvals, pending sales, stock transfers, stock take, creating purchases/returns/expenses | Read-only `GET /purchases`, `GET /returns`, `GET /finance/entries`; `POST /stock/receipts` & `/sales` | Pre-purchase approvals, transfers, pending sales, stock take, `Mkeka`, and creating purchases/returns/expenses require `web-session`. |
| **Support Reply & Thread Messages** | Sending support chat messages & reading thread messages | Only `GET /support/conversations` exists; `support` in `web-session` | Cannot send support replies natively via `/api/v1`. |
| **Business Settings, Warrant Terms, Periods, Reviews, Activity, Public Profile** | Full account configuration, analytics, and audit logs | All in `web-session` only; `GET /reports/warrants` is summary counts only | Full settings, rich-text terms, period management, CSV reports, reviews, activity logs, and public profile require `web-session`. |
| **File Uploads (`multipart/form-data`)** | Business/store logo uploads, contact CSV imports | **0 upload endpoints** in `/api/v1` | All file uploads must use `web-session`. |

---

## 2. Incomplete Contracts on Existing `/api/v1` Endpoints

1. **Untyped `SuccessResponse` Payloads:**  
   - `POST /auth/web-session` (missing exact handoff URL / token response shape).
   - `GET /warrants/form-options` (missing structure for periods, default terms, regions, notification defaults, and settings flags).
   - `GET /subscriptions/status` (missing subscription/package/entitlement schema).
   - `GET /reports/warrants` (missing exact counts/status schema, plus missing date/store filters).
   - Mutation responses for `POST /warrants`, `POST /stock/receipts`, `POST /sales`, `POST /invoices` (missing created entity ID, updated credit balance, or verification URL fields).
2. **Untyped `Context` Sub-Objects & Permissions:**  
   - `Context.user` and `Context.business` have `additionalProperties: true` with zero named fields.
   - `Context.permissions` is `string[]` with zero documented permission key strings.
3. **Untyped `ListData.items` Across All 13 List/Suggestion Endpoints:**  
   - Field names, types, nullability, and cashier redaction behavior (buying price / profit) are undocumented for warrants, customers, stock products, sales, invoices, purchases, returns, notifications, SMS campaigns, support conversations, and finance entries.
4. **Missing Query Filters & Pagination Consistency:**  
   - `GET /dashboard` and `GET /reports/warrants` lack date-range filters (`date_filter`, `from`, `to`).
   - `GET /reports/warrants` lacks `store_id`.
   - `GET /sms/campaigns`, `GET /support/conversations`, and `GET /finance/entries` return `ListResponse` (which requires `pagination`) without declaring `page`/`per_page` parameters.
5. **Single-Location `store_id` Constraint Mismatch:**  
   - `Context.active_store_id` can be `null` (single-location merchants with `stores: []`), yet `StockReceiptCreateRequest` and `InvoiceCreateRequest` require `store_id: integer (minimum: 1)`.
6. **Undocumented Refresh Token TTL & `error.code` Catalog:**  
   - Refresh token lifetime and exact machine-readable `error.code` values (for `401`, `403`, `409`, `422`, `429`) are omitted.
