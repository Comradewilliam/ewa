# TASK 006E — Native Customers Directory, Multi-Store Context Switcher & Native Warrant Issuance Flow (Milestone 4)

- **Project:** eWarrant Native Android Application (`ewarrant_mobile`)
- **Branch:** `feature/task-006e-customers-store-and-create-warrant` (branched from `feature/task-006d-web-session-handoff` @ `d505be2`)
- **Date:** `2026-12-19`
- **Production Safety:** Confirmed — **zero** live production writes (`POST /warrants`, `PUT /context/store`) executed; all mutation & read contracts verified via mocked `ApiClient` adapters and provider overrides.

---

## 1. Summary of Changes

### 1.1 Envelope Polish (`lib/shared/models/api_envelopes.dart`)
- Updated `PaginatedListData.fromJson` to parse `next_cursor` safely whether it arrives as a `String` or `num`, returning `null` if blank.

### 1.2 Native Customers Directory (`lib/features/customers/`)
- Added `CustomerSummary` (`domain/customer_models.dart`), `ApiCustomerRepository` (`data/customer_repository.dart` calling `GET /customers` with `per_page`, `cursor`/`page`, `search`, omitting `store_id` when `activeStoreId == null`), `CustomersDirectoryController` (`presentation/customers_controller.dart` with `_requestEpoch` race guard, `userId`/`businessId` scoping, and non-logout `403` handling), and `CustomersDirectoryView` + `OwnerCustomersScreen` (`presentation/customers_directory_view.dart`).
- Replaced the **Customers** tab placeholder in `CashierDashboardShell` with `CustomersDirectoryView(isCashier: true)`.
- Added a direct native **Customers Directory** shortcut card on `OwnerHomeView` launching `OwnerCustomersScreen`.

### 1.3 Multi-Store Active Context Switcher (`PUT /api/v1/context/store`)
- Added `AuthRepository.updateActiveStore` (`PUT /context/store`) and `AuthController.switchActiveStore` (calls `PUT /context/store` then authoritatively refreshes `GET /context`, automatically invalidating store-scoped providers `dashboardDataProvider`, `warrantsDirectoryProvider`, and `customersDirectoryProvider`).
- Implemented `StoreSwitcherButton` (`lib/features/stores/presentation/store_switcher_sheet.dart`) in both `OwnerDashboardShell` (allowing `"All Allowed Stores"`) and `CashierDashboardShell` (assigned branches only), with a scrollable bottom sheet and strict **single-location guard** (`stores.length <= 1` hides the switcher and short-circuits API calls so single-location accounts never trigger `422 invalid_store`).

### 1.4 Native Warrant Issuance Flow (`lib/features/warrants/`)
- Added `WarrantFormOptions`, `WarrantyPeriodOption`, pure Dart `sanitizeHtmlToPlainText` (`plainTermsText`), `CustomerSuggestion`, `ProductSuggestion`, `WarrantItemDraft`, `CreateWarrantRequest` (strictly omitting `store_id` when `null`), and `CreatedWarrantResult` (`domain/warrant_form_models.dart`).
- Extended `ApiWarrantRepository` (`data/warrant_repository.dart`) with `fetchFormOptions` (`GET /warrants/form-options`), `suggestCustomers` (`GET /customer-suggestions`), `suggestProducts` (`GET /product-suggestions`), and `createWarrant` (`POST /warrants` with mandatory UUID v4 `Idempotency-Key` header).
- Built `CreateWarrantScreen` (`presentation/create_warrant_screen.dart`) featuring:
  - `GET /warrants/form-options` loading + retry state
  - Non-blocking `Out of Warrant Credits` warning banner when `warrant_credits <= 0`
  - Tanzania phone validation (`06`/`07`/`+255`) + debounced customer & product autosuggest
  - Multi-row `rows[]` editor (Product Name, Serial/IMEI, Qty, Selling Price — zero `buying_price`/`purchase_price` exposure)
  - Warranty Period chips, `Record as Sale` toggle, Notification Channel selector (`sms`/`whatsapp`/`none`), and collapsible sanitized `Warranty Terms Preview`
  - **Idempotency-Key discipline:** generates one UUID v4 per submission attempt, reuses the exact same key on network/timeout retry, and regenerates only after the user edits inputs or succeeds
  - Inline `422 validation_failed` field error mapping directly under matching inputs
  - Post-success invalidation of `warrantsDirectoryProvider`, `dashboardDataProvider`, and `creditBalancesProvider`, plus confirmation dialog with `Done` and Owner-only `View / Export in Web Portal` (`view-warrant` + `uuid`)
- Wired RBAC-gated **+ Issue Warrant** FAB onto `WarrantsDirectoryView` (always visible for Owners; visible for Cashiers **only** when `permissions.contains('create_warrant')`).

---

## 2. Quality Gate Results

- **`flutter analyze --no-pub`:** `0` issues (`No issues found!`)
- **`flutter test --no-pub`:** **128/128 tests passing**
  - All **121** prior tests passing
  - Added **7** new unit & widget test cases in `test/features/customers_store_and_create_warrant_006e_test.dart` covering numeric/string `next_cursor`, `WarrantFormOptions` + `terms_html` sanitization, `POST /warrants` UUID `Idempotency-Key` & `store_id` omission, Cashier Tab 3 Customers `403` non-logout, single-location vs multi-store Store Switcher, `CreateWarrantScreen` `Idempotency-Key` retry preservation + `422` field error mapping + regeneration after edit, and Cashier `create_warrant` RBAC gating.
- **Git Hygiene:** Pre-existing unstaged `.gitignore` and untracked `devtools_options.yaml` were excluded from the commit.
