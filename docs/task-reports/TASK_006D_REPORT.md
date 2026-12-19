# TASK 006D (with TASK 006C-R1) — Live `SCH-01` Contract Fixes, Hardened `WebSessionHandoffService` & Owner 40-Module Hub

- **Project:** eWarrant Native Android Application (`ewarrant_mobile`)
- **Branch:** `feature/task-006d-web-session-handoff` (branched from `feature/task-006c-dashboard-credits-warrants` @ `58b3115`)
- **Date:** `2026-12-19`
- **Production Safety:** Confirmed — zero live production `POST /auth/web-session` or write calls executed; all verification performed through hardened mock adapters and injectable `WebSessionUrlLauncher`.

---

## 1. Part 1 — Live Production Contract & Hardening Fixes (`TASK 006C-R1`)

1. **Unified List Envelope (`lib/shared/models/api_envelopes.dart`):**
   - Upgraded `PaginatedListData.fromJson` to support both the verified live `{ records, total, next_cursor, applied_filters }` contract (primary) and OpenAPI `{ items, pagination }` fallback.
   - Added `nextCursor`, `appliedFilters`, and `hasMore` to `PaginatedListData`.
   - Synthesizes `PaginationMeta` accurately when `pagination` is omitted.
2. **Cursor Pagination & Single-Location `store_id` Safety (`lib/features/warrants/`):**
   - Updated `ApiWarrantRepository.listWarrants` and `WarrantsDirectoryController` to pass `cursor=<next_cursor>` on load-more when present (falling back to `page`) and strictly omit `store_id` whenever `activeStoreId == null` (preventing `422 invalid_store` on single-location accounts).
3. **`WarrantSummary` Live Shape & Recursive Cashier Redaction (`lib/features/warrants/domain/warrant_models.dart`):**
   - Added `number` to `_knownKeys` and `warrantHashCode` extraction alongside `hash_code`, `short_code`, and `code`.
   - Upgraded `redactedForCashier()` to recursively strip sensitive cost/profit keys (`buying_price`, `purchase_price`, `cost_price`, `buying_cost`, `profit`, `margin`, `net_profit`) across nested `Map` and `List` structures inside `extra`.
4. **Hardening Polish:**
   - Synced `_searchController` in `WarrantsDirectoryView.initState()` with `ref.read(warrantsDirectoryProvider).searchQuery`.
   - Updated `DashboardData.fromJson` so `total_sales` and `stock_value` default safely to `0.0` if omitted/`null` on Cashier payloads while still rejecting malformed non-numeric values.
   - Scoped `dashboardDataProvider`, `creditBalancesProvider`, and `warrantsDirectoryProvider` to `userId` and `businessId` in addition to `isAuthenticated` and `activeStoreId`.
5. **Verified Live Schema Documentation:**
   - Added [LIVE_SCHEMA_CONTRACTS_SCH01.md](../api-audit/LIVE_SCHEMA_CONTRACTS_SCH01.md) documenting the sanitized live contracts for `/warrants`, `/warrants/form-options` (`terms_html`), `/auth/web-session`, `/customers`, `/subscriptions/status`, `/reports/warrants`, `/support/conversations`, single-location `store_id` omission, and the unified `records / total / next_cursor / applied_filters` envelope.

---

## 2. Part 2 — Hardened `WebSessionHandoffService` & Owner 40-Module Hub (`TASK 006D`)

1. **Dependencies (`pubspec.yaml`):**
   - Added `url_launcher: ^6.3.1` (`6.3.3` resolved), launching strictly with `LaunchMode.inAppBrowserView` (Android Chrome Custom Tabs — never WebView, never copying cookies into Dart).
2. **Hardened Web-Session Layer (`lib/features/web_session/`):**
   - `WebSessionCatalog` (`domain/web_session_models.dart`): Complete typed catalog of all **40** official `POST /api/v1/auth/web-session` OpenAPI enum keys.
   - `WebSessionUrlValidator`: Strictly pins returned handoff URLs to `https://ewarrant.co.tz/mobile-auth.php` with a non-empty `code` query parameter, rejecting HTTP, external hosts, subdomains, non-443 ports, `userInfo`, fragments, `javascript:`, `file:`, and unexpected paths.
   - **Zero Token Leakage & No Caching:** `WebSessionHandoffData.toString()` redacts the URI; all validation and launch exceptions omit the raw URL and `code` parameter; handoff URLs are never cached or persisted (always requested fresh per user tap).
   - `ApiWebSessionRepository`: Enforces official module allowlist and canonical UUID validation for `view-warrant` `resource`, relying on `EndpointPolicy` (`retryAfterAuthRefresh: false`) so `POST /auth/web-session` never auto-replays silently.
   - `WebSessionHandoffService`: Injectable `WebSessionUrlLauncher` for clean testing and Custom Tabs execution.
3. **Owner 40-Module Hub & Warrant Card Handoff:**
   - Replaced placeholder Tabs 2 (`Operations`), 3 (`Messaging`), and 4 (`Manage`) in `OwnerDashboardShell` with searchable `OwnerModuleHubView`.
   - Visually badges `requiresStockAccess` modules as `LOCKED` when `stockDashboardAccess == false`.
   - **Google Play Billing Guard:** Displays an explicit confirmation dialog before launching billing-sensitive modules (`credits`, `subscriptions`).
   - Added **"View / Export in Web Portal"** (`module: "view-warrant"`, `resource: warrant.uuid`) on Owner `WarrantsDirectoryView` cards.
   - Confirmed `CashierDashboardShell` remains strictly isolated with zero Owner web-handoff links exposed.

---

## 3. Quality Gate Results

- **`flutter analyze --no-pub`:** `0` issues (`No issues found!`)
- **`flutter test --no-pub`:** **121/121 tests passing**
  - All **111** prior tests passing (including updated `WarrantRepository` signature)
  - Added **10** new unit & widget tests in `test/features/live_contracts_and_web_session_006d_test.dart` covering:
    - Live `records` + `total` + `next_cursor` + `applied_filters` parsing
    - `store_id` omission when `null` & `cursor` forwarding on next page
    - `WarrantSummary.number` extraction & recursive nested Cashier redaction
    - Resilient Cashier `DashboardData` parsing (`null`/omitted `total_sales` & `stock_value`)
    - Complete 40-module catalog verification
    - Strict `https://ewarrant.co.tz/mobile-auth.php?code=...` pinning rejections & zero token leakage in exceptions/`toString`
    - `ApiWebSessionRepository` validation & `POST /auth/web-session` transport policy
    - `WebSessionHandoffService` launch & sanitized error handling
    - Owner Hub tabs (search, stock locked badge, billing-sensitive confirmation guard, warrant `view-warrant` launch)
    - Cashier isolation (zero Owner web-portal handoff links on Cashier Warrants tab)
- **Git Hygiene:** Unstaged `.gitignore` and untracked `devtools_options.yaml` excluded from the commit.
