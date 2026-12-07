# Implementation Readiness Report — eWarrant Android Application

**Project:** eWarrant Native Android Application (Flutter)  
**Target Backend:** [https://ewarrant.co.tz/](https://ewarrant.co.tz/)  
**Date:** 2026-12-07  
**Prepared For:** Engineering Lead

---

## 1. Executive Readiness Verdict

> [!WARNING]
> **STATUS: NOT READY FOR PRODUCTION API INTEGRATION (BLOCKED ON P0 CLIENT DELIVERABLES)**  
> **STATUS: READY FOR P1 FOUNDATION SCAFFOLDING ONLY UPON ENGINEERING LEAD APPROVAL**

Across Discovery (Tasks 001 & 001.1) and the Owner Navigation Video Review (Task 002A), the **business requirements, web UI workflows, 20 module boundaries, 23 cashier permission switches, entitlement gates, and mobile-first Flutter architecture** are now thoroughly understood and reconciled.

However, **production mobile coding cannot safely begin** until the client delivers the **P0 Backend Contract Package**:
1. Official REST API documentation (only **2 endpoints** out of ~19 operational domains are HAR-confirmed).
2. Mobile authentication contract (JWT/token vs stateful `PHPSESSID` + CSRF).
3. Staging/test environment + test Business Owner & Cashier accounts (with unlocked Stock Dashboard, active Subscription, 2+ Stores, and test credits).

---

## 2. Reconciled Evidence Readiness Scorecard

| Engineering Dimension | Coverage / Confidence | Confirmed Basis | Critical Remaining Gap |
|---|---|---|---|
| **Business Requirements & Scope** | **High** | Client Confirmed directives (Online-only, Owner + Cashier, no customer login app, public QR verify) | Confirm Play Store policy alignment for in-app Selcom credit/package purchases & EN/SW localization. |
| **UI & Business Module Inventory** | **High (Structure)** / **Partial (Locked Views)** | 35 Nov 11 screenshots + 8m19s Nov 25 owner video covering 23+ sidebar screens, modals & public routes | Unlocked `Stock Dashboard`, unlocked `Public Profile`, `Warrant Products` page UI, and creation modals (`+ New Warrant`, `+ New Document`, `+ Add Cashier`) remain `NOT VISIBLE` in authentic captures. |
| **Roles & Permissions** | **Medium-High (Owner UI)** / **Unknown (Cashier UX & Backend)** | All 23 cashier permission switches + 2 financial visibility toggles observed (`VIDEO DIRECTLY OBSERVED`) | Cashier login UI, store-lock UX, and backend `403` enforcement remain `NOT VISIBLE` / `UNKNOWN`. |
| **REST API & Auth Contracts** | **Very Low (Blocker)** | Only `GET /api/notifications/state` and `GET /api/sms/logs` are `PRODUCTION NETWORK CONFIRMED` | **~90% of required REST endpoints and 100% of mobile auth token specs are `UNKNOWN` / unverified JS references.** |
| **Flutter Architecture & Mobile UX** | **High** | Feature-first Riverpod/Dio/GoRouter architecture refined with single-flight mutation safety & online-only guards | Auth interceptor strategy remains provisional pending P0 API specs. |

---

## 3. Summary of Key Reconciled Insights (From Tasks 001 + 002A)

1. **Both Authentic Capture Sets Used an Unfunded Owner Account:** Direct re-inspection of the Nov 11 screenshots proved that earlier discovery notes misdescribed locked states as unlocked. Neither Nov 11 nor Nov 25 captures show unlocked `Stock Dashboard`, `Public Profile`, or multi-store data.
2. **Granular 23-Switch Cashier Model:** Contrary to coarse early role assumptions, eWarrant allows Business Owners to toggle 23 specific operational permissions per Cashier (plus hide/show buying price and profit in Business Settings).
3. **Three Distinct Paywall / Entitlement Rules Observed:** `Stock Dashboard` (any 1 credit purchase unlocks forever), `Sender ID` (requires Warrant or SMS package), and `Public Profile` (requires active 1/6/12-month subscription).
4. **Selcom Confirmed Visually as Payment Provider:** Both Nov 11 credits and Nov 25 USSD checkout (`Tunasubiri malipo`) confirm `Active provider: Selcom` (`Selcom/TanQR`), while revealing a Tanzanian `06x` vs `07x` validation question (`04:38` vs `05:02`).
5. **Conditional Hidden Module (`Warrant Products`) & Multi-Type Invoices:** `Business Settings` exposes a toggle to show/hide `Warrant Products` in the sidebar, and `Invoices` covers `Invoice`, `Receipt`, and `Proforma` documents sharing `Warrant/Invoice Credits`.

---

## 4. Updated Top Implementation Risks

| Risk | Severity | Summary | Mitigation |
|---|---|---|---|
| **R-01: Undocumented APIs & Mobile Auth** | **Critical** | Building Flutter models or auth flows before receiving official API specs risks complete rework. | Hard P0 gate before wiring repositories; keep `AuthInterceptor` behind a strategy interface. |
| **R-02: Unverified Cashier Enforcement** | **High** | Unclear if the 23 switches are enforced server-side or only hidden in HTML templates, and how `View Stock` vs `Manage Stock Products` interact. | Require staging Cashier account and test matrix verification before releasing Cashier role support. |
| **R-03: Unlocked Stock & Document Flows Never Observed** | **High** | Entire inventory suite (`Stock`, `Returns`, `Pending Sales`, `Mkeka`, `Purchases`, `Expenses`) and `+ New Warrant` / `+ New Document` forms were never captured unlocked/open. | Isolate `Stock Dashboard` and `Public Profile` behind capability flags; verify unlocked flows first in staging. |
| **R-04: Mandatory Internet & Duplicate Transactions** | **Critical** | Unstable cellular networks can cause double warrant creation, double credit deduction, or duplicate Selcom pushes. | Mandatory `connectivity_plus` gate, single-flight button locks, GET-only retries, and server idempotency check. |
| **R-05: In-App Payment Compliance & Phone Regex** | **High** | Google Play policies on digital credit purchases and observed `061...` phone rejection could block merchant checkout. | Confirm Selcom API/checkout UX and Play compliance in T-P0-04 before building billing screens. |

---

## 5. Recommended Gate Sequence & Next Step

1. **Immediate Action (Engineering Lead / Project Owner):** Deliver [client-technical-requirements.md](file:///c:/Users/new/Documents/ewarranty-project/ewa/docs/engineering/client-technical-requirements.md) to the client/backend team to clear **P0 Blockers (`T-P0-01` through `T-P0-04`)**.
2. **Optional Parallel Approval (While Waiting on P0):** Engineering Lead may authorize **P1 Foundation (`T-P1-01` to `T-P1-04`)**—initializing the Flutter project, Material 3 `Barlow` theme, `GoRouter` shell, reusable mobile widgets, and typed exception/connectivity layers with **zero mocked production guesses** until API docs arrive.
3. **Production Integration Start:** Authorized only after P0 deliverables pass verification on staging.

---

## 6. Blueprint Deliverables Index

- [official-module-inventory.md](file:///c:/Users/new/Documents/ewarranty-project/ewa/docs/engineering/official-module-inventory.md)
- [functional-requirements.md](file:///c:/Users/new/Documents/ewarranty-project/ewa/docs/engineering/functional-requirements.md)
- [roles-permissions-matrix.md](file:///c:/Users/new/Documents/ewarranty-project/ewa/docs/engineering/roles-permissions-matrix.md)
- [mobile-screen-blueprint.md](file:///c:/Users/new/Documents/ewarranty-project/ewa/docs/engineering/mobile-screen-blueprint.md)
- [api-requirements-matrix.md](file:///c:/Users/new/Documents/ewarranty-project/ewa/docs/engineering/api-requirements-matrix.md)
- [flutter-architecture.md](file:///c:/Users/new/Documents/ewarranty-project/ewa/docs/engineering/flutter-architecture.md)
- [development-backlog.md](file:///c:/Users/new/Documents/ewarranty-project/ewa/docs/engineering/development-backlog.md)
- [client-technical-requirements.md](file:///c:/Users/new/Documents/ewarranty-project/ewa/docs/engineering/client-technical-requirements.md)
- [implementation-readiness-report.md](file:///c:/Users/new/Documents/ewarranty-project/ewa/docs/engineering/implementation-readiness-report.md)
