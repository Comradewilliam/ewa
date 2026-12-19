# TASK 006F — Native Inventory, Sales & Invoices (Milestone 5A)

- **Project:** eWarrant Native Android Application (`ewarrant_mobile`)
- **Branch:** `feature/task-006f-inventory-sales-invoices` (branched from `feature/task-006e-customers-store-and-create-warrant` @ `00663aa`)
- **Date:** `2026-12-19`
- **Production Safety:** Confirmed — **zero** live production writes (`POST /stock/receipts`, `POST /sales`, `POST /invoices`) executed; all read/write contracts verified via mocked `ApiClient` adapters and provider overrides.

---

## 1. Summary of Changes

### 1.1 TASK 006E Polish (`lib/features/warrants/presentation/create_warrant_screen.dart`)
- Added `'sms_whatsapp'` support to `_normalizeNotificationMode` and the notification selector chips when `options.whatsappEnabled == true` (matching OpenAPI `WarrantCreateRequest.notification_mode`).
- Decremented `_activeProductRowIndex` in `_removeRow(index)` when removing an earlier row so product suggestions stay aligned.

### 1.2 Native Inventory & Stock Receipts (`lib/features/inventory/`)
- Added `StockProductSummary` (defensive `records`/`next_cursor` parser with recursive `redactedForCashier()` stripping `buying_price`, `purchase_price`, `cost_price`, `buying_cost`, `profit`, `margin`, `net_profit`), `StockReceiptCreateRequest` (omitting `store_id` when `null`), and `StockReceiptResult` (`domain/inventory_models.dart`).
- Added `ApiInventoryRepository` (`data/inventory_repository.dart`) for `GET /stock/products` and idempotent `POST /stock/receipts`.
- Added `StockProductsController`, `StockProductsScreen` (searchable, paginated, locked-stock banner with Play-policy confirmation dialog for Owner unlock handoff, non-logout `403` handling, RBAC-gated `+ Add Stock Receipt` FAB), and `CreateStockReceiptScreen` (UUID v4 `Idempotency-Key` retry discipline, `422` inline field errors, Cashier cost-field isolation).

### 1.3 Native Sales & Stock-Backed Quick Sale (`lib/features/sales/`)
- Added `SaleSummary` (defensive parser with recursive `redactedForCashier()` profit/cost redaction), `CreateSaleRequest` + `SaleItemDraft` (matching OpenAPI `SaleCreateRequest`/`SaleItemInput`, omitting `store_id` when `null`), and `CreatedSaleResult` (`domain/sales_models.dart`).
- Added `ApiSalesRepository` (`data/sales_repository.dart`) for `GET /sales` and idempotent `POST /sales`.
- Added `SalesDirectoryController`, `SalesDirectoryScreen` (`403` non-logout, RBAC-gated `+ Quick Sale` FAB), and `CreateSaleScreen` (stock-only product autosuggest via `GET /product-suggestions?stock_only=true`, payment mode chips, optional `create_warrant` + `warranty_days`, UUID v4 `Idempotency-Key` retry preservation, `422` inline field errors, invalidating `sales`, `stock`, `warrants`, `dashboard`, and `credits` providers on success).

### 1.4 Native Invoices & Create Invoice (`lib/features/invoices/`)
- Added `InvoiceSummary`, `CreateInvoiceRequest` + `InvoiceRowDraft` (matching OpenAPI `InvoiceCreateRequest`, omitting `store_id` when `null`), and `CreatedInvoiceResult` (`domain/invoice_models.dart`).
- Added `ApiInvoiceRepository` (`data/invoice_repository.dart`) for `GET /invoices` and idempotent `POST /invoices`.
- Added `InvoicesDirectoryController`, `InvoicesDirectoryScreen` (`403` non-logout, RBAC-gated `+ Create Invoice` FAB), and `CreateInvoiceScreen` (`invoice`/`receipt`/`proforma` selector, SMS/WhatsApp notification selector, multi-row line items, UUID v4 `Idempotency-Key` retry discipline, `422` inline field errors).

### 1.5 Native-First `OwnerModuleHubView` Wiring
- Updated `lib/features/web_session/presentation/owner_module_hub_view.dart` so all 7 native-backed modules (`customers`, `stock`, `stock-receipts`, `sales`, `invoices`, `create-invoice`, `create-warrant`) display a green `NATIVE` badge and navigate directly to their native Flutter screen on tap, while keeping a secondary **"Open in Web Portal"** icon button (`WebSessionHandoffService`) for full web parity.
- Kept `CashierDashboardShell` strictly RBAC-isolated (zero Owner web-handoff links, zero buying prices or profit totals).

---

## 2. Quality Gate Results

- **`flutter analyze --no-pub`:** `0` issues (`No issues found!`)
- **`flutter test --no-pub`:** **134/134 tests passing**
  - All **128** prior tests passing (with `live_contracts_and_web_session_006d_test.dart` updated to tap the secondary `Open in Web Portal` icon button on `Customers Directory`)
  - Added **6** new unit & widget test cases in `test/features/inventory_sales_invoices_006f_test.dart` covering recursive Cashier cost/profit redaction on `StockProductSummary` & `SaleSummary`, UUID `Idempotency-Key` + `null` `store_id` omission on `POST /stock/receipts`, `POST /sales`, and `POST /invoices`, Cashier `403` non-logout & FAB gating on `StockProductsScreen`, `CreateSaleScreen` `Idempotency-Key` retry preservation + `422` field error mapping, `CreateInvoiceScreen` submission, and `OwnerModuleHubView` `NATIVE` routing.
- **Git Hygiene:** Pre-existing unstaged `.gitignore` and untracked `devtools_options.yaml` were excluded from the commit.
