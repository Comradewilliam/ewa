# Flutter Application Architecture Specification

**Project:** eWarrant Native Android Application (Flutter / Dart 3.x)  
**Architecture Style:** Feature-First Clean Modular Architecture  
**Status:** Provisional Implementation Architecture (awaiting official API & Auth contracts before production networking implementation)

---

## 1. Confirmed Architectural Principles

1. **Online-Only Operation (`Client Confirmed`):** Active internet connectivity is mandatory. No local SQLite/Hive offline business store, stale-write queue, or background conflict synchronization will be built.
2. **Feature-First Modularity:** Each business domain lives in `lib/features/<feature>/` with cohesive `data/`, `domain/`, and `presentation/` layers.
3. **Provisional Authentication Abstraction:** Because the mobile authentication mechanism (Bearer JWT vs token vs session cookie) is **`UNKNOWN` / `REQUIRES CLIENT CONFIRMATION`**, credential storage and `AuthInterceptor` will be isolated behind an abstract `AuthCredentialStore` and `AuthHeaderStrategy` interface.
4. **Role & Permission Separation:** `Business Owner` and `Cashier` access checks combine role verification, the **23 observed permission capabilities**, and **account entitlement flags** (`Stock Dashboard`, `Public Profile`, `Sender ID`), while treating backend API responses (`403 Forbidden`) as the authoritative boundary.
5. **Transaction Safety on Flaky Mobile Networks:** Mutation endpoints (creating warrants, sales, payments, bulk SMS) are strictly **non-retryable** automatically and protected by UI single-flight locks.

---

## 2. Recommended Technology Stack (Minimal & Purposeful)

| Concern | Package / Approach | Rationale |
|---|---|---|
| **State Management** | `flutter_riverpod` + `riverpod_annotation` | Built-in `AsyncValue` cleanly models Loading/Data/Error states for online-only REST requests; compile-time safety; easy test overrides. |
| **Networking** | `dio` | Supports custom interceptors (`AuthInterceptor`, `RetryInterceptor` for idempotent GETs, `ErrorInterceptor`), multipart file uploads (logos), and binary downloads (PDF/PNG/CSV). |
| **Navigation & Guards** | `go_router` | Declarative URL/deep-link routing (`ewarrant.co.tz/...` public QR links) and unified auth/role/permission redirect guards. |
| **Credential Storage** | `flutter_secure_storage` | Encrypted Android Keystore storage for provisional session tokens/credentials (no plaintext `SharedPreferences` for secrets). |
| **Connectivity Detection** | `connectivity_plus` + API reachability checks | Detects device network interface state (`Wi-Fi`/`cellular`/`none`) only; **not** treated as proof that `ewarrant.co.tz` is reachable. Paired with real API network-error handling and backend reachability checks. |
| **Barcode / QR Scanning** | `mobile_scanner` | Fast counter scanning of IMEI/serial barcodes and public warranty QR certificates (with manual text fallback). |
| **Charts** | `fl_chart` | Lightweight charts for `Reports` breakdowns (`Monthly Warrant Trend`, `Top Products`, etc.). |
| **Sharing** | `share_plus` | Native Android share sheet for PDF/PNG warranty certificates, invoices, and CSV reports. |

*Explicitly Excluded from Initial Scope:* `local_auth` (biometrics), Bluetooth ESC/POS thermal printing libraries, `firebase_messaging` (FCM), `contacts_service` / `READ_CONTACTS`, and local offline DBs (`sqflite` / `drift` / `hive`).

---

## 3. Directory & Package Structure

```text
lib/
├── app/
│   ├── app.dart                        # Root MaterialApp.router + global connectivity overlay
│   ├── router/
│   │   ├── app_router.dart             # GoRouter tree (Public, Auth, Owner Shell, Cashier Shell)
│   │   └── route_guards.dart           # Redirect logic (unauth -> login, 23-permission + entitlement checks)
│   └── theme/
│       ├── app_colors.dart             # Primary #1E3675, Accent #F8D800, Semantic status colors
│       ├── app_typography.dart         # Barlow typography scale
│       └── app_theme.dart              # Material 3 light theme
├── core/
│   ├── config/                         # Flavor/Env Base URL configuration (staging vs production)
│   ├── errors/
│   │   ├── app_exception.dart          # Typed failures (Network, Unauthorized, Forbidden, Validation, Server)
│   │   └── error_mapper.dart           # Maps Dio & HTTP codes cleanly
│   ├── network/
│   │   ├── dio_client.dart             # Configured timeouts & JSON/Multipart defaults
│   │   ├── auth_interceptor.dart       # Provisional header injection + contract-driven 401 handling
│   │   ├── store_scope_interceptor.dart# Provisional store context header/param injection
│   │   ├── retry_interceptor.dart      # GET-only exponential backoff (1s, 2s, 4s); NEVER retries POST/PUT/PATCH/DELETE
│   │   └── connectivity_service.dart   # Interface state (connectivity_plus) + backend reachability/error signals
│   ├── permissions/
│   │   ├── permission_keys.dart        # Constants for the 23 observed Cashier permissions + entitlements
│   │   └── access_controller.dart      # Evaluates role + permissions + entitlements + visibility flags
│   ├── storage/
│   │   └── secure_session_store.dart   # Encrypted storage wrapper
│   └── utils/                          # TZ phone formatter/validator, TZS currency formatter, date presets
├── features/
│   ├── auth/                           # Login, Owner Register, Forgot Password, Session state
│   ├── verification/                   # Public unauthenticated QR scanner & certificate view
│   ├── dashboard/                      # KPIs, Financial Summary, Date filters, Store switcher, Notification poll
│   ├── warrants/                       # List, Issue Warrant form, Detail, PDF/PNG share
│   ├── inventory/                      # Stock Dashboard (Entitlement gate + modular sub-features pending API)
│   ├── documents/                      # Invoices, Receipts, Proformas, Quick Sale
│   ├── customers/                      # Customer directory, Add/Edit sheet, Google Contacts view
│   ├── products/                       # Conditional Warrant Products module + autocomplete repository
│   ├── reviews/                        # Customer Reviews KPIs & feed
│   ├── cashiers/                       # Cashier list, 23-permission grouped editor, store assignment
│   ├── stores/                         # Store CRUD, Logo upload, Merge Stores confirmation flow
│   ├── messaging/                      # Bulk SMS wizard, WhatsApp status/replies, Templates, Sender ID, SMS Logs
│   ├── billing/                        # Credits, Credit Packages, Selcom USSD modal/status, Credit History
│   ├── reports/                        # Warrant Reports charts, detail table, CSV export
│   ├── activity/                       # Activity Audit Log / Special Notifications
│   ├── support/                        # Support chat threads & composer
│   └── settings/                       # Business Settings, Warrant Terms editor, Warrant Periods, Public Profile gate
└── shared/
    └── widgets/                        # EwConnectivityBanner, EwSingleFlightButton, EwEntitlementGateCard, etc.
```

---

## 4. Networking, Error Handling & Auth Architecture (`Dio` + `Riverpod`)

```mermaid
flowchart LR
    Widget[Screen / Form] --> Controller[Riverpod AsyncNotifier]
    Controller --> Guard{Network Interface Available?}
    Guard -- No --> OfflineErr[Show No-Interface Banner / Retry]
    Guard -- Yes --> Repo[Feature Repository]
    Repo --> Dio[Dio Client]
    Dio --> A[AuthInterceptor - Provisional]
    A --> S[StoreScopeInterceptor - Provisional]
    S --> R[RetryInterceptor - GET Only]
    R --> E[ErrorInterceptor - Network, 401, 403, 422, 5xx]
    E --> API[eWarrant Backend API]
```

### Key Safeguards
1. **Connectivity vs. Backend Reachability (`connectivity_plus`):** `connectivity_plus` only reports whether a device network interface (`Wi-Fi`, `cellular`, `none`) is active—it does **not** prove internet access or that the eWarrant API (`ewarrant.co.tz`) is reachable (captive portals, DNS failures, upstream drops, and server outages still occur). The networking layer relies on real `Dio` network-error handling (timeouts, socket/DNS errors, `5xx`) and explicit backend reachability checks when probing recovery.
2. **Provisional `AuthInterceptor` (`401` Handling):** Abstracts token vs cookie vs CSRF injection behind a strategy interface. HAR 1 establishes only that `GET /api/notifications/state` returns `401` when unauthenticated (and `200` when authenticated in HAR 2/3); it does not establish that every `401` indicates an expired mobile session. Session expiry, token refresh (if supported), reauthentication, and credential clearing on `401` will strictly follow the official authentication contract.
3. **Idempotent-Only Retries (`RetryInterceptor`):** Retries **only** `GET` requests (such as `GET /api/notifications/state`, `GET /api/sms/logs`, dashboard KPIs, and lists) up to 3 times on socket timeout/connection reset. All `POST`/`PUT`/`PATCH`/`DELETE` requests bypass retry to avoid duplicate warranty charges, duplicate SMS campaigns, or double USSD payment pushes.
4. **Validation & Authorization Mapping (`ErrorInterceptor`):**
   - `403`: Do **not** assume `403` responses distinguish Cashier permission denial from account entitlement restrictions (`Stock Dashboard`, `Public Profile`, `Sender ID`) unless the backend provides distinguishable error codes/payloads. Without distinct backend error codes, treat `403` generically as authorization denial and rely on session/profile/entitlement state for specific UI guidance.
   - `422` / `400`: Preserves server validation messages (e.g., TZ phone validation message observed at `04:38` in video) to display in field-level UI errors or snackbars.
5. **Notification Polling Lifecycle:** `AppLifecycleListener` starts `GET /api/notifications/state` polling only when the app is `resumed` and authenticated, pausing automatically in `paused`/`inactive` background states to preserve battery and cellular data.

---

## 5. Role & Capability-Based Routing (`GoRouter`)

`route_guards.dart` inspects a unified `SessionCapabilities` state populated from the login response or a dedicated session/profile/context endpoint (pending official auth contract):
- **Unauthenticated Routes:** `/login`, `/register`, `/forgot-password`, `/verify`, `/verify/:code` (always accessible without login).
- **Owner Shell vs Cashier Shell (`PROPOSED MOBILE UX DESIGN`):**
  - The 5-tab Business Owner shell, Cashier shell, Operations Hub, and Quick Action Sheet are recommended mobile UX patterns pending prototype approval.
  - Business Owners pass all permission gates (`isOwner == true`), subject only to **entitlement gates** (`hasUnlockedStock`, `hasActiveSubscription`, `canRequestSenderId`) and optional sidebar settings (`showWarrantProductsMenu`).
  - Cashiers access only routes matching their assigned permission keys (e.g., `create_warrant`, `view_warrants`, `view_invoices`, `send_marketing_sms`, etc.) and have buying price/profit UI masked unless `showBuyingPriceToCashiers` / `showProfitToCashiers` are enabled (`REQUIRES CLIENT CONFIRMATION`).

---

## 6. Testing Strategy

| Layer | Scope | Tooling | Pre-API Mockability |
|---|---|---|---|
| **Unit Tests** | Domain validators (TZ phone formatting, 11-char Sender ID rule, SMS 160-char credit calculation), DTO parsers (matching HAR 2 & 3 schemas first), `AccessController` permission matrix across all 23 switches. | `flutter_test`, `mocktail` | Full (before backend docs) |
| **Provider / State Tests** | `Riverpod` `ProviderContainer` overrides testing `AsyncValue` loading/error/retry, single-flight mutation locking, contract-defined `401` handling, network reachability failures, store context changes. | `flutter_test`, `riverpod` | Full (P1 Foundation; unblocked) |
| **Widget Tests** | Form validation, `EwEntitlementGateCard`, `EwConnectivityBanner`, Cashier 23-switch grouped UI, `Merge Stores` confirmation gate (`MERGE`). | `flutter_test` | Full (P1 Foundation; unblocked) |
| **API Contract & Integration Tests** | Live staging tests against official REST endpoints once client supplies specs & test resources: Login (Owner + Cashier), multi-store switching (requires multi-store data), unlocked Stock workflows (requires unlocked Stock Dashboard), Warrant issue + credit deduction (requires testing credits), `GET /api/sms/logs`, Public QR verification. | `integration_test`, `dio` test suite | **Blocked on official API/auth specs & module test prerequisites** |
