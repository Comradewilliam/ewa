# TASK 006C — Live Read-Only Dashboard, Credit Balances & Warrants Directory (Milestone 2)

- **Project:** eWarrant Native Android Application (`ewarrant_mobile`)
- **Branch:** `feature/task-006c-dashboard-credits-warrants` (branched from `feature/flutter-foundation` @ `5ea8696`)
- **Date:** `2026-12-19`
- **Read-Only Compliance:** Confirmed — **zero** write/mutation endpoints (`POST /warrants`, `PUT /context/store`, etc.) were called or wired.

---

## 1. Summary of Changes

### 1.1 Dashboard & Credit Balances (`lib/features/dashboard/`, `lib/features/credits/`)
- Added `DashboardData` (`lib/features/dashboard/domain/dashboard_models.dart`) matching the documented OpenAPI `Dashboard` schema (`warrant_count`, `total_sales`, `stock_value`, `sms_credits`, `document_credits`, `whatsapp_credits`, `trial_active`, `stock_subscription_active`, `stock_dashboard_access`, `stock_access_model`), with convenience getters `isOutOfDocumentCredits` and `isStockLocked`.
- Added `CreditBalancesData` (`lib/features/credits/domain/credit_models.dart`) matching OpenAPI `CreditBalances` (`sms`, `warrant`, `whatsapp`).
- Implemented `ApiDashboardRepository` (`GET /dashboard?store_id=...`) and `ApiCreditsRepository` (`GET /credits/balances`) over the hardened `ApiClient`, preserving `EndpointPolicy`, zero-redirect enforcement, `SuccessEnvelope` parsing, `ErrorMapper`, and the mandatory `AuthTokenRefresher` session gate.
- Added Riverpod providers (`dashboardDataProvider`, `creditBalancesProvider`) scoped to `authControllerProvider` (`isAuthenticated` and `activeStoreId`), supporting pull-to-refresh and clean loading/error states.
- Upgraded `OwnerDashboardShell` Home tab (`OwnerHomeView`) with:
  - Compact business/user/store header + pull-to-refresh
  - Live Dashboard KPIs (`Warrants`, `Total Sales`, `Stock Value`, `Account Plan`)
  - Non-blocking **Out of Document Credits** warning banner when `document_credits <= 0`
  - **Stock Dashboard Locked** notice when `stock_dashboard_access == false` (displaying `stock_access_model` when present)
  - Live Credit Balances (`Warrant`, `SMS`, `WhatsApp`)
  - Compact account/store/permissions summary & read-only `/context` + `/me` verification controls
- Upgraded `CashierDashboardShell` Branch Home tab (`CashierHomeView`) with:
  - Store-scoped operational metrics (`Branch Warrants` count & document credit availability indicator)
  - Strict redaction of `stock_value` and owner-only financial totals (`total_sales`)
  - Graceful `403 Forbidden` handling without invalidating or logging out the cashier session

### 1.2 Read-Only Warrants Directory (`lib/features/warrants/`)
- Implemented defensive `WarrantSummary` (`lib/features/warrants/domain/warrant_models.dart`) for the untyped `ListData.items` response (`SCH-01`):
  - Safely reads `id`, `uuid`/`warrant_uuid`, `hash_code`/`short_code`/`code`, `customer_name` (including nested `customer.name`), `phone` (including `customer_phone`/`customer.phone`), `product_name` (including `item_name`/`product.name`), `serial_number`/`imei`/`serial`, `price`/`unit_price`/`selling_price`/`total_price`, `status`/`warranty_status`, `issued_at`/`created_at`, and `expires_at`/`expiry_date`.
  - Retains unknown keys safely in `extra` without crashing on missing optional fields.
  - Enforces `redactedForCashier()` to strip `buying_price`, `purchase_price`, `cost_price`, `buying_cost`, `profit`, `margin`, and `net_profit` for Cashier sessions.
- Implemented `ApiWarrantRepository` (`GET /warrants` with `page`, `per_page`, `search`, `store_id`) using `PaginatedListData<WarrantSummary>`.
- Implemented `WarrantsDirectoryController` (`warrantsDirectoryProvider`) and `WarrantsDirectoryView` replacing the Warrants tab placeholder in both `OwnerDashboardShell` and `CashierDashboardShell`, supporting search, pull-to-refresh, pagination (`Load more warrants`), empty/error states, and non-logout `403 Forbidden` handling.

---

## 2. Live Read-Only Verification & `SCH-01` Payload Capture Status

- **Workspace Credential Check:** No local Owner or Cashier test credential files (`.env`, test secrets) were present in the local workspace.
- **Production Read-Only Smoke Status:** Live production calls to `GET /dashboard`, `GET /credits/balances`, `GET /warrants`, and Cashier `POST /auth/login` + `GET /context` were **not** executed in this session due to absent local credentials.
- **`SCH-01` Status:**
  - `GET /dashboard` and `GET /credits/balances` are already fully typed in `ewarrant-openapi.yaml` (`Dashboard` and `CreditBalances`) and verified via automated repository/model tests.
  - `GET /warrants` (`ListData.items`) and live Cashier `GET /context` (`user.role` and 23 `permissions[]` keys) remain open for live sanitized payload capture once read-only test credentials or a staging environment are provided. The defensive `WarrantSummary` parser is ready to ingest live payloads safely without breaking on unannounced fields.

---

## 3. Quality Gate & Test Results

- **Static Analysis:** `flutter analyze --no-pub` -> **0 issues (`No issues found!`)**
- **Automated Test Suite:** `flutter test --no-pub` -> **111/111 tests passing**
  - All **97** existing foundation, security (`S-01`–`S10`), auth, router, and shared widget tests preserved untouched and passing.
  - Added **14** new unit and widget tests across:
    - `test/features/dashboard_credits_warrants_models_and_repos_006c_test.dart` (`DashboardData`, `CreditBalancesData`, defensive `WarrantSummary` + Cashier redaction, `ApiDashboardRepository`, `ApiCreditsRepository`, `ApiWarrantRepository` over `ApiClient`)
    - `test/features/dashboard_and_warrants_ui_006c_test.dart` (Owner Home KPIs, credits, 0-credit warning banner, locked stock banner; Warrants tab populated/paginated/search/empty/error states; Cashier Home `stock_value`/`total_sales` redaction, Cashier `buying_price`/`purchase_price` stripping, and `403 Forbidden` non-logout handling on both Dashboard and Warrants tabs)
- **Hygiene:** Pre-existing unstaged `.gitignore` and untracked `devtools_options.yaml` were intentionally excluded from the commit.
