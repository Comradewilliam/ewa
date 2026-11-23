# Open Questions & Production Inquiries

## 1. Executive Summary

This document consolidates all outstanding technical, operational, and architectural inquiries that require clarification from the project engineering lead and client backend engineering team prior to initiating Flutter application implementation.

Questions are categorized and ranked by implementation priority (**P0: Blocker**, **P1: High**, **P2: Medium**).

---

## 2. Priority Inquiries Matrix

### Priority 0: Architectural & Security Blockers (Required Before Phase 1)

| # | Domain | Question | Impact if Unresolved |
| :- | :--- | :--- | :--- |
| **Q01** | **Authentication** | Does the production backend provide a stateless token endpoint (e.g. `POST /api/auth/token` returning JWT Bearer tokens), or does it currently only support stateful PHP session cookies (`PHPSESSID`)? | Blocks network client setup and secure storage design. Mobile apps should not scrape web session cookies. |
| **Q02** | **API Documentation** | Is there an official OpenAPI / Swagger specification, Postman collection, or documentation for production REST API endpoints? | High risk of endpoint mismatches. Development cannot rely on AI prototype PHP files. |
| **Q03** | **Staging Environment** | Is there a staging/sandbox backend environment available (`staging.ewarrant.co.tz` or test API URL), or will testing be performed on a sandboxed test merchant account on production? | Mandatory to avoid creating mock or accidental records in production. |
| **Q04** | **Test Account** | Can the client provide authorized credentials for a dedicated test Business Owner account (with 2+ configured store branches and a linked test Cashier account)? | Required to execute authenticated manual verification and write integration tests. |

---

### Priority 1: Core Functional & Integration Inquiries (Required Before Phase 2)

| # | Domain | Question | Impact if Unresolved |
| :- | :--- | :--- | :--- |
| **Q05** | **Payments / Top-up** | How are Warrant and SMS credit purchases fulfilled on mobile? Is there an STK Push (USSD push) mobile money API (e.g. M-Pesa / Tigo Pesa via Selcom / DPO), or is payment redirected to a secure web checkout view? | Dictates whether payment is native in-app or uses in-app webview checkout. |
| **Q06** | **Cashier Permissions** | Are Cashier permissions returned as a granular list of capabilities (e.g. `['create_warrant', 'view_stock']`), or is access control handled strictly on the backend per role? | Affects client-side UI permission guard implementation. |
| **Q07** | **Stock Adjustments** | What is the exact API contract for recording inventory movement (Stock In, Stock Out, Transfer between branches)? | Necessary to implement the Stock Dashboard module accurately. |
| **Q08** | **SMS / WhatsApp Triggers**| When a warranty is created via API (`/api/warrants/create`), does the backend automatically dispatch SMS and WhatsApp messages, or must the mobile app make secondary dispatch calls? | Prevents duplicate messaging or missed customer dispatches. |
| **Q09** | **Real-Time Updates** | Are background alerts (notifications, credit changes, reviews) planned to use Firebase Cloud Messaging (FCM) push notifications, or should the mobile app rely on periodic polling of `/api/notifications/state`? | Impacts battery life, data consumption, and server load on production backend. |

---

### Priority 2: Enhancements & Peripheral Inquiries (Phase 3)

| # | Domain | Question | Impact if Unresolved |
| :- | :--- | :--- | :--- |
| **Q10** | **Printer Support** | Is Bluetooth ESC/POS thermal printing (58mm/80mm) required for physical counter receipts, or is digital sharing (WhatsApp/PDF) sufficient? | Affects hardware peripheral dependencies in Android manifest. |
| **Q11** | **Contact Import** | For Google Contacts, should the Android app use local device contacts (`READ_CONTACTS`), or must it replicate the cloud Google OAuth web flow? | Device contacts are significantly faster and more intuitive for mobile users. |
| **Q12** | **App Language** | Is Swahili language localization required alongside English in the initial mobile release? (The website UI currently mixes English labels with Swahili descriptions e.g. "Stock Dashboard ni bure — nunua credits mara moja tu"). | Dictates `flutter_localizations` setup from Day 1. |
