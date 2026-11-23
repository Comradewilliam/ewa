# Flutter Technical Architecture Proposal

## 1. Executive Summary

This proposal outlines the recommended native Android application architecture for **eWarrant** using **Flutter** (Dart 3.x).

The architecture is designed for production reliability, responsiveness across low-to-mid-range Android devices common in East Africa, clean separation of concerns, and full testability.

> [!NOTE]
> All architecture recommendations remain provisional until the project engineering lead reviews this proposal and the client backend team provides official REST API documentation.

---

## 2. Architectural Principles

1. **Feature-First Organization:** High cohesion by grouping domain models, UI screens, widgets, and state controllers by feature rather than layer.
2. **Unidirectional Data Flow:** State flows down via immutable data models; actions flow up through defined notifiers/controllers.
3. **Stateless Network Layer:** Clean abstraction over HTTP calls using `Dio`, with custom interceptors for authentication, retries, and error handling.
4. **Declarative Role-Based Routing:** Deep-linkable routing with `GoRouter`, utilizing synchronous redirect guards for `business_owner`, `cashier`, and unauthenticated states.
5. **Secure Local Storage:** Cryptographically protected credential and session caching via Android Keystore.
6. **Graceful Offline Degradation:** Clear feedback when network drops, with optimistic UI updates where appropriate.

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
│   ├── storage/                        # Secure storage, shared preferences
│   │   └── secure_storage_service.dart
│   └── utils/                          # Phone formatters, currency, date utils
├── features/                           # Feature-First Modules
│   ├── auth/                           # Login, register, forgot password, biometrics
│   │   ├── data/ (repositories, DTOs, data sources)
│   │   ├── domain/ (models, validation)
│   │   └── presentation/ (screens, controllers, widgets)
│   ├── dashboard/                      # Overview KPIs, date range filters, store switcher
│   ├── warrants/                       # Issue warrant, warranty directory, certificate view
│   ├── verification/                   # Public QR scanner & verification card
│   ├── inventory/                      # Stock dashboard, catalog, barcode search
│   ├── sales/                          # Invoices, quick sales, receipt printing
│   ├── customers/                      # Customer CRM, directory, local contact import
│   ├── staff/                          # Cashier management, store branch setup
│   ├── messaging/                      # Bulk SMS composer, templates, logs, WhatsApp status
│   ├── billing/                        # Credit top-up, subscription packages, payments
│   ├── reports/                        # Financial analytics, warrant charts, exports
│   └── settings/                       # Business profile, warranty terms, durations, support
└── shared/
    ├── widgets/                        # Reusable buttons, cards, text fields, loaders
    └── extensions/                     # Dart extensions on BuildContext, String, DateTime
```

---

## 4. State Management Evaluation: Riverpod vs. BLoC

| Evaluation Criteria | Riverpod (v2 with Code Generation) | BLoC (flutter_bloc) |
| :--- | :--- | :--- |
| **Boilerplate & Verbosity** | **Low:** Minimal boilerplate with `@riverpod` annotations. | **High:** Requires Events, States, BLoCs, and Mapper files per feature. |
| **Compile-Time Safety** | **Very High:** Provider dependencies verified at compile-time. | **High:** Strong type safety, but runtime provider lookup errors possible. |
| **Asynchronous State** | **Built-in:** `AsyncValue` elegantly handles loading, data, and error states with pattern matching. | **Manual:** Requires explicit `LoadingState`, `LoadedState`, `ErrorState` subclasses. |
| **Scoping & Lifecycle** | **Automatic:** `autoDispose` cleans up state when screens leave navigation stack. | **Manual:** Requires `BlocProvider` scoping in widget tree. |
| **Testability** | **Excellent:** Simple provider overrides in tests without mocking BuildContext. | **Excellent:** Highly testable using `bloc_test`. |
| **Learning Curve** | **Moderate:** Gentle learning curve for Flutter engineers. | **Moderate-High:** Event-driven architecture requires discipline. |

### Architectural Recommendation: Riverpod 2.x
**Riverpod** is recommended as the primary state management framework for eWarrant due to its superior developer velocity, built-in `AsyncValue` handling for API operations, compile-time safety, and zero reliance on Flutter's widget tree context for dependency injection.

---

## 5. Networking Architecture (Dio)

```mermaid
flowchart LR
    UI[Feature Controller] --> Repo[Repository]
    Repo --> Client[Dio API Client]
    Client --> Int1[AuthInterceptor]
    Int1 --> Int2[RetryInterceptor]
    Int2 --> Int3[ErrorInterceptor]
    Int3 --> Remote[eWarrant Backend API]
```

### Key Interceptors:
1. **`AuthInterceptor`:**
   - Injects `Authorization: Bearer <accessToken>` into every outgoing request.
   - Automatically handles `401 Unauthorized` responses by attempting silent token refresh via `refreshToken`.
   - Queues concurrent failing requests while refresh is in flight to avoid duplicate refresh calls.
2. **`RetryInterceptor`:**
   - Detects connection timeouts or network socket drops (common in cellular 2G/3G transitions).
   - Retries idempotent `GET` requests up to 3 times with exponential backoff (1s, 2s, 4s).
3. **`ErrorInterceptor`:**
   - Translates raw HTTP status codes (400, 403, 404, 500) and network exceptions into user-friendly domain `AppException` types with Swahili/English localized error messages.

---

## 6. Routing & Navigation (`GoRouter`)

The application routes are structured with declarative redirect guards:

```dart
// Conceptual GoRouter redirect guard structure
redirect: (context, state) {
  final authState = ref.read(authNotifierProvider);
  final isLoggingIn = state.matchedLocation == '/login' || state.matchedLocation == '/register';
  final isPublicVerify = state.matchedLocation.startsWith('/verify');

  // Allow unauthenticated public verification
  if (isPublicVerify) return null;

  // If unauthenticated, redirect to login
  if (!authState.isAuthenticated) return isLoggingIn ? null : '/login';

  // If already authenticated and visiting login, go to dashboard
  if (isLoggingIn) return '/dashboard';

  // Role-based route guard: Restrict Cashiers from Owner routes
  final isCashier = authState.user?.role == UserRole.cashier;
  final ownerOnlyRoutes = ['/billing', '/reports', '/cashiers', '/stores', '/settings'];
  if (isCashier && ownerOnlyRoutes.any((r) => state.matchedLocation.startsWith(r))) {
    return '/dashboard'; // Redirect unauthorized access
  }

  return null;
}
```

---

## 7. UI Design System & Typography

- **Primary Brand Color:** `#1E3675` (Deep Navy Blue — authority, security, trust)
- **Secondary Accent:** `#F8D800` (Vibrant Golden Yellow — quick actions, alerts, badges)
- **Neutral Palette:** Slate grays (`#0F172A`, `#334155`, `#64748B`, `#F8FAFC`)
- **Typography:** **Barlow** (Google Font)
  - Headings: `Barlow SemiBold` & `Bold` (700/800)
  - Body: `Barlow Regular` & `Medium` (400/500)
  - Numbers & Currencies: `Barlow Bold` with tabular numbers
- **Form Controls:** Modern filled or outlined inputs with high-contrast borders and clear focus rings.

---

## 8. Hardware & Native Capabilities

1. **Optical Scanner (`mobile_scanner`):**
   - Camera scanner powered by Google ML Kit.
   - Detects Barcodes (EAN-13, Code 128) and 2D QR codes in <100ms.
   - Torch (flashlight) toggle for dim counter environments.
2. **Thermal Receipt Printing:**
   - Bluetooth connection to 58mm/80mm ESC/POS mini printers.
   - Formats receipt text, store logo, QR code link, and warranty certificate number.
3. **Biometrics (`local_auth`):**
   - Fingerprint / Face Unlock for fast, secure cashier and merchant session resumption.

---

## 9. Comprehensive Testing Strategy

| Test Layer | Focus & Scope | Framework / Tools | Coverage Target |
| :--- | :--- | :--- | :---: |
| **Unit Tests** | Repositories, DTO JSON deserialization, validation logic, formatting utilities. | `flutter_test`, `mocktail` | **85%+** |
| **State Tests** | Riverpod Notifiers, state transitions, async error handling. | `flutter_test`, container overrides | **90%+** |
| **Widget Tests** | Form inputs, buttons, custom cards, dialogs, responsive layout wrapping. | `flutter_test`, `golden_toolkit` | **75%+** |
| **Integration Tests** | Critical end-to-end flows: Login -> Create Warrant -> Verify Certificate -> Logout. | `integration_test` | **Core Flows** |
