# Flutter Technical Architecture Proposal

## 1. Executive Summary

This proposal outlines the recommended native Android application architecture for **eWarrant** using **Flutter** (Dart 3.x).

The architecture is designed for production reliability, responsiveness across low-to-mid-range Android devices, clean separation of concerns, and full testability under mandatory internet connectivity.

> [!NOTE]
> All architecture recommendations remain provisional until the project engineering lead reviews this proposal and the client backend team provides official REST API documentation.

---

## 2. Architectural Principles & Confirmed Constraints

1. **Mandatory Internet Connectivity:** The application requires internet connectivity at all times to query and mutate data on the shared eWarrant backend. No offline database synchronization is supported.
2. **Feature-First Organization:** High cohesion by grouping domain models, UI screens, widgets, and state controllers by feature rather than layer.
3. **Unidirectional Data Flow:** State flows down via immutable data models; actions flow up through defined notifiers/controllers.
4. **Stateless Network Layer:** Clean abstraction over HTTP calls using `Dio`, with custom interceptors for authentication, retries, and error handling.
5. **Protection Against Duplicate Submissions:** Debouncing and in-flight request locks on checkout, quick sales, and warranty creation forms to prevent double-spending credits or creating duplicate warrants on flaky networks.
6. **Graceful Network Degradation:** Real-time connectivity monitoring, clear loading indicators, and informative error states with retry buttons for dropped connections.
7. **Declarative Role-Based Routing:** Deep-linkable routing with `GoRouter`, utilizing redirect guards to enforce Business Owner vs. Cashier permissions.

---

## 3. Project Directory Structure

```text
lib/
├── app/
│   ├── app.dart                        # Root MaterialApp configuration
│   ├── router/                         # GoRouter configuration & route guards
│   │   ├── app_router.dart
│   │   └── route_guards.dart
│   └── theme/                          # Design system, colors, typography
│       ├── app_colors.dart             # Primary #1E3675, Secondary #F8D800
│       ├── app_theme.dart              # Material 3 light/dark themes
│       └── app_typography.dart         # Barlow font definitions
├── core/
│   ├── constants/                      # API endpoints, storage keys, app config
│   ├── errors/                         # Failure types, exceptions, error mapper
│   ├── network/                        # Dio client, interceptors, connectivity
│   │   ├── api_client.dart
│   │   ├── auth_interceptor.dart
│   │   ├── error_interceptor.dart
│   │   └── retry_interceptor.dart
│   ├── storage/                        # Secure storage, preferences
│   │   └── secure_storage_service.dart
│   └── utils/                          # Phone formatters, currency, date utils
├── features/                           # Feature-First Modules
│   ├── auth/                           # Login, register, forgot password
│   │   ├── data/ (repositories, DTOs, data sources)
│   │   ├── domain/ (models, validation)
│   │   └── presentation/ (screens, controllers, widgets)
│   ├── dashboard/                      # Overview KPIs, date range filters, store switcher
│   ├── warrants/                       # Issue warrant, warranty directory, certificate view
│   ├── verification/                   # Public QR scanner & verification card (unauthenticated)
│   ├── inventory/                      # Stock dashboard, catalog, barcode search
│   ├── sales/                          # Invoices, quick sales, receipt view
│   ├── customers/                      # Customer CRM, directory
│   ├── staff/                          # Cashiers management, store branch setup
│   ├── messaging/                      # Bulk SMS composer, templates, logs, WhatsApp status
│   ├── billing/                        # Credit top-up, subscription packages, payments
│   ├── reports/                        # Financial analytics, warrant charts
│   └── settings/                       # Business profile, warranty terms, durations, support
└── shared/
    ├── widgets/                        # Reusable buttons, cards, text fields, loaders, error banners
    └── extensions/                     # Dart extensions on BuildContext, String, DateTime
```

---

## 4. State Management Evaluation: Riverpod vs. BLoC

| Evaluation Criteria | Riverpod (v2 with Code Generation) | BLoC (flutter_bloc) |
| :--- | :--- | :--- |
| **Boilerplate & Verbosity** | **Low:** Minimal boilerplate with `@riverpod` annotations. | **High:** Requires Events, States, BLoCs, and Mapper files per feature. |
| **Compile-Time Safety** | **High:** Provider dependencies verified at compile-time. | **High:** Strong type safety, but runtime provider lookup errors possible. |
| **Asynchronous State** | **Built-in:** `AsyncValue` handles loading, data, and error states with pattern matching. | **Manual:** Requires explicit `LoadingState`, `LoadedState`, `ErrorState` subclasses. |
| **Scoping & Lifecycle** | **Automatic:** `autoDispose` cleans up state when screens leave navigation stack. | **Manual:** Requires `BlocProvider` scoping in widget tree. |
| **Testability** | **High:** Simple provider overrides in tests without mocking BuildContext. | **High:** Highly testable using `bloc_test`. |

### Architectural Recommendation: Riverpod 2.x
**Riverpod** is recommended as the primary state management framework for eWarrant due to its built-in `AsyncValue` handling for API operations, compile-time safety, clean code generation, and zero coupling to Flutter's widget tree context.

---

## 5. Networking & Error Handling Architecture (Dio)

```mermaid
flowchart LR
    UI[Feature Controller] --> Repo[Repository]
    Repo --> Client[Dio API Client]
    Client --> Int1[AuthInterceptor]
    Int1 --> Int2[RetryInterceptor]
    Int2 --> Int3[ErrorInterceptor]
    Int3 --> Remote[eWarrant Backend API]
```

### Key Interceptors & Network Safeguards:
1. **`AuthInterceptor`:**
   - Injects credentials (Bearer token or session header as confirmed by backend team) into every outgoing request.
   - Intercepts `401 Unauthorized` responses and redirects to login when credentials expire.
2. **`RetryInterceptor`:**
   - Detects connection drops or timeouts on cellular networks.
   - Retries idempotent `GET` requests up to 3 times with exponential backoff (1s, 2s, 4s).
   - **Never** retries non-idempotent mutation requests (`POST /api/warrants/create`, `POST /api/sales`) to prevent duplicate transactions.
3. **`ErrorInterceptor`:**
   - Translates raw HTTP status codes (400, 403, 404, 500) and socket exceptions into clean domain `AppException` types with actionable error messages.
4. **Duplicate Submission Protection:**
   - Form submit buttons disable immediately upon tap and display a progress indicator until the server responds.

---

## 6. Routing & Navigation (`GoRouter`)

The application routes are structured with declarative redirect guards:

- **Public Unauthenticated Routes:**
  - `/login`: Merchant and Cashier login.
  - `/register`: Business Owner registration.
  - `/forgot-password`: Password reset.
  - `/verify` and `/verify/:code`: Public warranty verification (available without logging in).
- **Authenticated Routes:**
  - `/dashboard`: Main executive dashboard.
  - `/warrants`: Warranty certificates directory.
  - `/warrants/create`: New warrant creation form.
  - `/inventory`: Stock and product catalog.
  - `/sales`: Invoices and quick sales.
  - `/customers`: Customer CRM directory.
- **Business Owner-Exclusive Routes (Guarded):**
  - `/staff`: Cashiers management.
  - `/stores`: Multi-branch configuration.
  - `/billing`: Warrant and SMS credits purchase.
  - `/reports`: Financial and sales reporting.
  - `/settings`: Business profile and warranty terms.

---

## 7. UI Design System & Typography

- **Primary Brand Color:** `#1E3675` (Deep Navy Blue)
- **Secondary Accent:** `#F8D800` (Vibrant Golden Yellow)
- **Neutral Palette:** Slate grays (`#0F172A`, `#334155`, `#64748B`, `#F8FAFC`)
- **Typography:** **Barlow** (Google Font)
  - Headings: `Barlow SemiBold` & `Bold`
  - Body: `Barlow Regular` & `Medium`
- **Responsive Controls:** High-contrast touch targets, clear input validation states, and accessible loading skeletons.

---

## 8. Initial Scope vs. Optional Future Enhancements

### Approved Initial Scope:
- Core business modules matching confirmed website capabilities.
- Camera barcode and QR scanner (`mobile_scanner`) for serial numbers, IMEI tags, and public verification.
- Mandatory internet connectivity with robust error banners and safe retries.
- Digital receipt sharing via native Android Intent share sheet.

### Optional Future Enhancements (Post-MVP — Not in Initial Scope):
- **Biometric Authentication (`local_auth`):** Fingerprint / Face Unlock for fast session unlock.
- **Bluetooth Thermal Printing:** ESC/POS receipt printing for counter hardware.
- **Push Notifications:** Firebase Cloud Messaging (FCM) for background alerts.
- **Native Device Contact Picker:** Reading device contacts (`READ_CONTACTS`) as an alternative to cloud Google Contacts sync.

---

## 9. Testing Strategy

| Test Layer | Focus & Scope | Framework / Tools |
| :--- | :--- | :--- |
| **Unit Tests** | Repositories, DTO JSON deserialization, form validation logic, formatting utilities. | `flutter_test`, `mocktail` |
| **State Tests** | Riverpod Notifiers, state transitions, async error handling. | `flutter_test`, container overrides |
| **Widget Tests** | Form inputs, buttons, custom cards, dialogs, responsive layout rendering. | `flutter_test` |
| **Integration Tests** | Critical end-to-end flows: Login -> Create Warrant -> Verify Certificate -> Logout. | `integration_test` |
