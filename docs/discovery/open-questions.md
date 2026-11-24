# Open Questions & Production Inquiries

## 1. Executive Summary

This document consolidates all outstanding technical and architectural inquiries that require clarification from the project engineering lead and client backend engineering team prior to initiating Flutter application implementation.

Questions are ranked by implementation priority (**P0: Blocker**, **P1: High**, **P2: Medium / Optional Future Consideration**).

---

## 2. Priority Inquiries Matrix

### Priority 0: Architectural & Security Blockers (Required Before Implementation)

| # | Domain | Question | Current Status | Impact if Unresolved |
| :- | :--- | :--- | :--- | :--- |
| **Q01** | **Authentication** | Does the production backend provide a stateless token endpoint (e.g. `POST /api/v1/auth/token` returning Bearer JWT tokens), or does it currently only support stateful PHP session cookies (`PHPSESSID`)? | **Unknown / Requires Verification** | Blocks network client setup and secure storage design. Mobile apps should not scrape web session cookies. |
| **Q02** | **API Documentation** | Is there an official OpenAPI / Swagger specification, Postman collection, or documentation for production REST API endpoints? | **Unknown / Requires Verification** | High risk of endpoint mismatches. Development cannot rely on AI prototype PHP files. |
| **Q03** | **Staging Environment** | Is there a staging/sandbox backend environment available (`staging.ewarrant.co.tz` or test API URL), or will testing be performed on a sandboxed test merchant account on production? | **Unknown / Requires Verification** | Mandatory to avoid creating mock or accidental records in production. |
| **Q04** | **Test Credentials** | Can the client provide authorized credentials for a dedicated test Business Owner account (with 2+ configured store branches and a linked test Cashier account)? | **Unknown / Requires Verification** | Required to execute authenticated manual verification and write integration tests. |

---

### Priority 1: Core Functional & Integration Inquiries (Required Before Phase 2)

| # | Domain | Question | Current Status | Impact if Unresolved |
| :- | :--- | :--- | :--- | :--- |
| **Q05** | **Payments / Top-up** | How are Warrant and SMS credit purchases fulfilled on mobile? Is there an STK Push (USSD push) mobile money API, or is payment redirected to a secure web checkout view? | **Unknown / Requires Verification** | Dictates whether payment is native in-app or uses an in-app webview checkout. |
| **Q06** | **Cashier Permissions** | Are Cashier permissions returned as a granular list of capabilities (e.g. `['create_warrant', 'view_stock']`), or is access control handled strictly on the backend per role? | **Unknown / Requires Verification** | Affects client-side UI permission guard implementation. |
| **Q07** | **Stock Adjustments** | What is the exact API contract for recording inventory movement (Stock In, Stock Out, Transfer between branches)? | **Unknown / Requires Verification** | Necessary to implement the Stock Dashboard module accurately. |
| **Q08** | **SMS / WhatsApp Triggers**| When a warranty is created via API (`/api/warrants/create`), does the backend automatically dispatch SMS and WhatsApp messages, or must the mobile app make secondary dispatch calls? | **Unknown / Requires Verification** | Prevents duplicate messaging or missed customer dispatches. |
| **Q09** | **Real-Time Updates** | Should the mobile app rely on periodic polling of `/api/notifications/state` on resume, or is Firebase Cloud Messaging (FCM) planned for the future? | **Unknown / Requires Verification** | Affects network polling interval and battery efficiency. |

---

### Priority 2: Enhancements & Peripheral Inquiries (Optional Future Considerations)

| # | Domain | Question | Current Status | Impact if Unresolved |
| :- | :--- | :--- | :--- | :--- |
| **Q10** | **Printer Support** | Is Bluetooth ESC/POS thermal printing required for physical counter receipts, or is digital sharing via WhatsApp/PDF sufficient for initial release? | **Optional Future Enhancement** | Kept out of initial scope. To be evaluated if requested. |
| **Q11** | **Contact Import** | For customer imports, should the app rely on cloud Google Contacts sync, or is local device contact reading (`READ_CONTACTS`) preferred for Android? | **Optional Future Enhancement** | Kept out of initial scope pending client feedback. |
| **Q12** | **App Language** | Is Swahili language localization required alongside English in the initial mobile release? | **Pending Client Feedback** | Dictates `flutter_localizations` setup from Day 1. |
