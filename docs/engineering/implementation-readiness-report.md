# Implementation Readiness Report — eWarrant Android Application

**Project:** eWarrant Native Android Application (Flutter)  
**Target Backend:** [https://ewarrant.co.tz/](https://ewarrant.co.tz/)  
**Date:** 2026-12-07  
**Prepared For:** Engineering Lead

---

## 1. Executive Readiness Verdict

> [!WARNING]
> **STATUS: APPROVED FOR TASK 005 FLUTTER FOUNDATION (EXCLUDING PAYMENT UI & PURCHASE INTEGRATION)**  
> **STATUS: NOT READY FOR PRODUCTION-LIKE WRITE TESTING OR PAYMENT FLOWS (BLOCKED ON STAGING, SCHEMA COMPLETIONS & PLAY BILLING DECISION)**

Across Discovery (Tasks 001–003.1), the Official `/api/v1` OpenAPI Audit (Task 004), and Confirmed Client Decisions (Task 004.1), the architecture, official mobile v1 endpoints (`31` operations across `28` paths), and platform constraints are reconciled:
- **Flutter Foundation (Task 005)** can proceed immediately and independently of staging availability, missing CRUD endpoints, and payment policy resolution—strictly excluding payment UI, Selcom checkout, external payment CTAs, and `web-session` implementation.
- **Production-Like Write Integration Testing** requires a provisioned **staging environment** (separate base URL, isolated DB, Owner/Cashier test accounts, representative data, sandbox, cleanup).
- **Missing CRUD Endpoints** are client-agreed (`backend-api-extension-register.md`) but not yet implemented/documented; web-only modules will use `POST /auth/web-session` only after its full contract is verified.
- **Google Play Billing Compliance** blocks any Selcom/external purchase UI pending formal decision between Google Play Billing, a consumption-only app, or an established policy exception.

---

## 2. Reconciled Evidence Readiness Scorecard

| Engineering Dimension | Coverage / Confidence | Confirmed Basis | Critical Remaining Gap |
|---|---|---|---|
| **Business Requirements & Scope** | **High** | Google Play Store distribution confirmed; `POST /auth/web-session` approved for web-only modules; missing CRUD APIs agreed by client | Resolve Google Play Billing policy decision before any purchase UI/Selcom CTA (`9858738`, `13821247`, `10281818`). |
| **UI & Business Module Inventory** | **High (Structure)** / **Partial (Locked Views)** | 35 Nov 11 screenshots + 8m19s Nov 25 owner video covering 23+ sidebar screens, modals & public routes | Unlocked `Stock Dashboard`, unlocked `Public Profile`, `Warrant Products` page UI, and creation modals (`+ New Warrant`, `+ New Document`, `+ Add Cashier`) remain `NOT VISIBLE` in authentic captures. |
| **Roles & Permissions** | **Medium-High (Owner UI)** / **Unknown (Cashier UX & Backend)** | All 23 cashier permission switches + 2 financial visibility toggles observed (`VIDEO DIRECTLY OBSERVED`) | Exact `Context.permissions[]` strings, Cashier `web-session` authorization, and `403` `error.code` taxonomy require backend confirmation. |
| **REST API & Auth Contracts** | **Medium-High (`/api/v1` Spec)** / **Partial (Inner Schemas & Missing CRUD)** | Official OpenAPI `3.1.0` (`https://ewarrant.co.tz/api/v1/openapi`, 31 operations, Bearer + rotating refresh tokens, `Idempotency-Key`) | Inner `Context`/`ListData` schemas, `web-session` contract details, staging environment, and client-agreed CRUD extensions ([backend-api-extension-register.md](./backend-api-extension-register.md)). |
| **Flutter Architecture & Mobile UX** | **High (Provisional)** | Feature-first Riverpod/Dio/GoRouter architecture refined with single-flight mutation safety & online-only guards | Auth interceptor strategy remains provisional pending P0 API specs; proposed Owner 5-tab / Cashier / Operations Hub / Quick Action Sheet navigation is `PROPOSED MOBILE UX DESIGN` pending prototype approval. |

---

## 3. Summary of Key Reconciled Insights (From Tasks 001 + 002A)

1. **Both Authentic Capture Sets Used an Unfunded Owner Account:** Direct re-inspection of the Nov 11 screenshots proved that earlier discovery notes misdescribed locked states as unlocked. Neither Nov 11 nor Nov 25 captures show unlocked `Stock Dashboard`, `Public Profile`, or multi-store data.
2. **Granular 23-Switch Cashier Model:** Contrary to coarse early role assumptions, eWarrant allows Business Owners to toggle 23 specific operational permissions per Cashier (plus hide/show buying price and profit in Business Settings).
3. **Three Distinct Paywall / Entitlement Gates Observed (Exact Rules Partial):** `Stock Dashboard` displays `"Unlock Stock Dashboard for free"` / `"Stock Dashboard ni bure – nunua credits mara moja tu"` (implying a credit purchase requirement, though the complete backend entitlement rule—minimum quantity, qualifying credit/package types, and adjustments—remains `UNKNOWN / REQUIRES CLIENT CONFIRMATION`); `Sender ID` states it requires a Warrant or SMS package; `Public Profile` states it requires an active 1/6/12-month subscription.
4. **Selcom Visually Observed on Web (Initiation Only):** Both Nov 11 credits and Nov 25 USSD modal (`Tunasubiri malipo` + `credit_purchase_initiated` log) show `Active provider: Selcom` (`Selcom/TanQR`), while payment completion was not executed and a Tanzanian `06x` vs `07x` validation question (`04:38` vs `05:02`) remains unresolved. Availability on the website does not establish permission for in-app use on Google Play.
5. **Conditional Hidden Module (`Warrant Products`) & Multi-Type Invoices:** `Business Settings` exposes a toggle to show/hide `Warrant Products` in the sidebar, and `Invoices` covers `Invoice`, `Receipt`, and `Proforma` documents sharing `Warrant/Invoice Credits`.

---

## 4. Updated Top Implementation Risks

| Risk | Severity | Summary | Mitigation |
|---|---|---|---|
| **R-01: Undocumented APIs & Mobile Auth** | **Critical** | Building Flutter models or auth flows before receiving official API specs risks complete rework. | Hard P0 gate before wiring repositories; keep `AuthInterceptor` behind a strategy interface. |
| **R-02: Unverified Cashier Enforcement** | **High** | Unclear if the 23 switches are enforced server-side or only hidden in HTML templates, and how `View Stock` vs `Manage Stock Products` interact. | Require staging Cashier account and test matrix verification before releasing Cashier role support. |
| **R-03: Unlocked Stock & Document Flows Never Observed** | **High** | Entire inventory suite (`Stock`, `Returns`, `Pending Sales`, `Mkeka`, `Purchases`, `Expenses`) and `+ New Warrant` / `+ New Document` forms were never captured unlocked/open. | Isolate `Stock Dashboard` and `Public Profile` behind capability flags; verify unlocked flows first in staging. |
| **R-04: Mandatory Internet & Duplicate Transactions** | **Critical** | `connectivity_plus` only detects network interface state, not eWarrant API reachability; unstable cellular networks can also cause double warrant creation, double credit deduction, or duplicate Selcom pushes. | Distinguish `connectivity_plus` from backend reachability via real API network-error handling and reachability checks, plus single-flight button locks, GET-only retries, and server idempotency check. |
| **R-05: Google Play Billing Compliance & Phone Regex** | **Critical** | Google Play distribution is confirmed and the client intends Selcom USSD push purchases, but **Tanzania is not listed in documented user-choice billing markets** and credits/subscriptions may constitute in-app digital features/cloud software services. Selcom must NOT be assumed permissible. | Exclude all Selcom checkout, payment UI, and external payment CTAs until formal compliance decision is signed off between Google Play Billing (Option A — not yet client-approved), Consumption-only app (Option B), or an established policy exception (Option C) per [9858738](https://support.google.com/googleplay/android-developer/answer/9858738), [13821247](https://support.google.com/googleplay/android-developer/answer/13821247), and [10281818](https://support.google.com/googleplay/android-developer/answer/10281818). |

---

## 5. Recommended Gate Sequence & Next Step

1. **Approved Now — Task 005 Flutter Foundation:** Initialize `ewarrant_mobile`, Material 3 `Barlow` theme, Riverpod/Dio/GoRouter architecture, `/api/v1` envelope/error abstractions, secure storage, connectivity/reachability layer, initial screens (with clearly marked mock dashboard data), and unit/widget tests—with **zero payment UI, zero Selcom checkout, and zero `web-session` implementation**.
2. **Parallel Client/Backend Deliverables:** Deliver [client-technical-requirements.md](./client-technical-requirements.md) and [backend-api-extension-register.md](./backend-api-extension-register.md) to obtain staging environment, `/api/v1` sample schemas, `web-session` verification contract, prioritized CRUD extensions, and formal Google Play Billing decision.
3. **Production-Like Integration Start:** Authorized only after staging environment, verified schemas, and billing compliance sign-off are complete.

---

## 6. Blueprint Deliverables Index

- [official-module-inventory.md](./official-module-inventory.md)
- [functional-requirements.md](./functional-requirements.md)
- [roles-permissions-matrix.md](./roles-permissions-matrix.md)
- [mobile-screen-blueprint.md](./mobile-screen-blueprint.md)
- [api-requirements-matrix.md](./api-requirements-matrix.md)
- [backend-api-extension-register.md](./backend-api-extension-register.md)
- [flutter-architecture.md](./flutter-architecture.md)
- [development-backlog.md](./development-backlog.md)
- [client-technical-requirements.md](./client-technical-requirements.md)
- [implementation-readiness-report.md](./implementation-readiness-report.md)
