# TASK 006G — Warrant Reports, Subscriptions, Notifications, Push Tokens & Remaining Native Modules (31/31 OpenAPI v1 Coverage)

- **Project:** eWarrant Native Android Application (`ewarrant_mobile`)
- **Branch:** `feature/task-006g-reports-notifications-and-remaining-modules` (branched from `feature/task-006f-inventory-sales-invoices` @ `d1296d0`)
- **Date:** `2026-12-19`
- **Production Safety:** Confirmed — **zero** live production `POST /devices/push-token` or write calls executed; all verification performed via mocked `ApiClient` adapters and provider overrides.

---

## 1. Milestone Achievement: 100% (31/31) Native OpenAPI v1 Coverage

With TASK 006G, every single operation documented in `ewarrant-openapi.yaml` (`v1.0.0`, 31 operations across 28 paths) is now wired natively in `ewarrant_mobile`:

| # | Endpoint | Native Implementation |
|---:|---|---|
| 1 | `GET /health` | `HealthData` + public `EndpointPolicy` |
| 2 | `POST /auth/login` | `ApiAuthRepository.login` + `AuthController` |
| 3 | `POST /auth/refresh` | `DioAuthRefreshExecutor` + `AuthTokenRefresher` |
| 4 | `POST /auth/logout` | `DioAuthLogoutExecutor` + `AuthController.logout` |
| 5 | `POST /auth/web-session` | `ApiWebSessionRepository` + `WebSessionHandoffService` (40 modules, Custom Tabs) |
| 6 | `GET /me` | `ApiAuthRepository.fetchMe` |
| 7 | `GET /context` | `ApiAuthRepository.fetchContext` |
| 8 | `PUT /context/store` | `ApiAuthRepository.updateActiveStore` + `StoreSwitcherButton` (single-location guarded) |
| 9 | `GET /dashboard` | `ApiDashboardRepository` + `OwnerHomeView` / `CashierHomeView` |
| 10 | `GET /credits/balances` | `ApiCreditsRepository.fetchBalances` + `OwnerHomeView` / `SubscriptionStatusScreen` |
| 11 | `GET /subscriptions/status` | `ApiCreditsRepository.fetchSubscriptionStatus` + `SubscriptionStatusScreen` (**006G**) |
| 12 | `GET /warrants` | `ApiWarrantRepository.listWarrants` + `WarrantsDirectoryView` |
| 13 | `GET /warrants/form-options` | `ApiWarrantRepository.fetchFormOptions` + `CreateWarrantScreen` |
| 14 | `POST /warrants` | `ApiWarrantRepository.createWarrant` + `CreateWarrantScreen` (UUID `Idempotency-Key`) |
| 15 | `GET /customer-suggestions` | `ApiWarrantRepository.suggestCustomers` + `CreateWarrantScreen` |
| 16 | `GET /product-suggestions` | `ApiWarrantRepository.suggestProducts` + `CreateWarrantScreen` / `CreateSaleScreen` |
| 17 | `GET /customers` | `ApiCustomerRepository` + `CustomersDirectoryView` / `OwnerCustomersScreen` |
| 18 | `GET /stock/products` | `ApiInventoryRepository.listProducts` + `StockProductsScreen` |
| 19 | `POST /stock/receipts` | `ApiInventoryRepository.createStockReceipt` + `CreateStockReceiptScreen` |
| 20 | `GET /purchases` | `ApiPurchasesRepository` + `PurchasesDirectoryScreen` (**006G**) |
| 21 | `GET /sales` | `ApiSalesRepository.listSales` + `SalesDirectoryScreen` |
| 22 | `POST /sales` | `ApiSalesRepository.createSale` + `CreateSaleScreen` |
| 23 | `GET /returns` | `ApiReturnsRepository` + `ReturnsDirectoryScreen` (**006G**) |
| 24 | `GET /invoices` | `ApiInvoiceRepository.listInvoices` + `InvoicesDirectoryScreen` |
| 25 | `POST /invoices` | `ApiInvoiceRepository.createInvoice` + `CreateInvoiceScreen` |
| 26 | `GET /notifications` | `ApiNotificationRepository.listNotifications` + `NotificationsScreen` (**006G**) |
| 27 | `POST /devices/push-token` | `ApiNotificationRepository.registerPushToken` + `PushTokenProvider` (**006G**) |
| 28 | `GET /sms/campaigns` | `ApiSmsCampaignsRepository` + `SmsCampaignsScreen` (**006G**) |
| 29 | `GET /reports/warrants` | `ApiReportsRepository` + `WarrantReportsScreen` (**006G**) |
| 30 | `GET /support/conversations` | `ApiSupportRepository` + `SupportConversationsScreen` (**006G**) |
| 31 | `GET /finance/entries` | `ApiFinanceRepository` + `FinanceEntriesScreen` (**006G**) |

---

## 2. Summary of TASK 006G Additions

1. **Warrant Reports (`lib/features/reports/`):** `WarrantReportSummary` (coercing live stringified counts `"1"`/`"0"` safely via `int.tryParse`), `ApiReportsRepository`, and `WarrantReportsScreen` with KPI cards, active ratio progress bar, `403` non-logout handling, and Owner web-portal shortcut.
2. **Subscriptions & Entitlements (`lib/features/credits/`):** `SubscriptionStatusData` (`active`, `ends_at`, `features[]`), `ApiCreditsRepository.fetchSubscriptionStatus`, and `SubscriptionStatusScreen` with live credit balances and Play-policy guarded web-portal links.
3. **Notifications & Push Token Service (`lib/features/notifications/`):** `AppNotificationSummary`, `PushTokenRegistrationRequest` (redacted `toString()`), `ApiNotificationRepository`, injectable `PushTokenProvider` (`UnprovisionedPushTokenProvider` until FCM `google-services.json` is configured), `NotificationsScreen`, and AppBar Notifications bell buttons in both `OwnerDashboardShell` and `CashierDashboardShell`.
4. **5 Remaining Read-Only Directories:**
   - **Purchases (`lib/features/inventory/`):** `PurchaseSummary` (with recursive Cashier cost/margin redaction) + `PurchasesDirectoryScreen`.
   - **Returns (`lib/features/sales/`):** `ProductReturnSummary` + `ReturnsDirectoryScreen`.
   - **SMS Campaigns (`lib/features/notifications/`):** `SmsCampaignSummary` + `SmsCampaignsScreen`.
   - **Support Conversations (`lib/features/support/`):** `SupportConversationSummary` (verified live `SCH-01` fields) + `SupportConversationsScreen`.
   - **Finance Entries (`lib/features/finance/`):** `FinanceEntrySummary` + `FinanceEntriesScreen` (strictly Owner-only or `view_financial_reports` permission guarded).
5. **`OwnerModuleHubView` Native Wiring:** Added `NATIVE` badges and direct native routing for `reports`, `subscriptions`, `purchases`, `returns`, `sms`, `support`, and `finance` (now 14 native-backed hub modules total) while preserving the secondary **Open in Web Portal** action.

---

## 3. Quality Gate Results

- **`flutter analyze --no-pub`:** `0` issues (`No issues found!`)
- **`flutter test --no-pub`:** **141/141 tests passing**
  - All **134** prior tests passing
  - Added **7** new unit & widget test cases in `test/features/reports_notifications_and_remaining_006g_test.dart` covering stringified `WarrantReportSummary` counts, `SubscriptionStatusData`, `SupportConversationSummary`, redacted `POST /devices/push-token`, unified `records` parsing + Cashier purchase redaction across Purchases/Returns/SMS/Support/Finance, `NotificationsScreen`, `FinanceEntriesScreen` Cashier RBAC guard, and `OwnerDashboardShell` bell + `Manage -> Warrant Reports` native navigation.
- **Git Hygiene:** Pre-existing unstaged `.gitignore` and untracked `devtools_options.yaml` were excluded from the commit.
