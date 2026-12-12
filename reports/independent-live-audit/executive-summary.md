# Independent Live eWarrant Audit — Executive Summary

**Audit Target:** [https://ewarrant.co.tz/](https://ewarrant.co.tz/)  
**Audit Method:** Direct, independent, read-only live browser inspection via Chrome DevTools (`Business Owner` and `Cashier` test accounts + unauthenticated public routes)  
**Audit Date:** 2026-12-12  
**Branch:** `qa/independent-live-audit`

> [!IMPORTANT]
> Every finding in this report series is derived solely from direct observation of the live hosted website and uses standardized evidence classifications: `DIRECTLY OBSERVED`, `NETWORK CONFIRMED`, `UI OBSERVED`, `INFERRED`, `NOT VERIFIED`, and `REQUIRES AUTHORIZATION`. Zero write transactions, payments, messages, or mutations were executed.

---

## 1. Key Audit Conclusions

1. **Multi-Page Server-Rendered PHP/Bootstrap Web Application + Internal AJAX Endpoints (`DIRECTLY OBSERVED` / `NETWORK CONFIRMED`):**  
   The live website serves HTML views under `/`, `/login`, `/register`, `/forgot-password`, `/verify?id={uuid}`, `/pages/business/*`, and `/pages/cashier/*` over HTTP/2 (`LiteSpeed`), backed by session-cookie authentication + CSRF header (`x-csrf-token`) AJAX calls to `/api/*` JSON/binary endpoints.
2. **25+ Functional Areas Discovered Under Business Owner (`DIRECTLY OBSERVED`):**  
   23 sidebar menu entries across 4 groups (`OVERVIEW`, `OPERATIONS`, `BILLING`, `SETTINGS`), plus `Warrant Products` (`/pages/business/products`, hidden from sidebar by default), dedicated warrant/invoice creation & view/edit routes, and unauthenticated public verification (`/verify?id={uuid}` via short links).
3. **Strict Entitlement Paywalls (`HTTP 402`) on Unfunded Account (`NETWORK CONFIRMED` / `UI OBSERVED`):**  
   `Stock Dashboard` (`/pages/business/stock-dashboard`), `Sales` (`/pages/business/sales?quick_sale=1`), `Stock Receipts` (`/pages/business/stock-receipts`), and `Public Profile` (`/pages/business/public-profile`) all returned **HTTP 402** on document load for the unfunded test business.
4. **Role-Scoped Cashier Portal & Permission Enforcement (`DIRECTLY OBSERVED` / `NETWORK CONFIRMED`):**  
   Signing in as the Cashier test user opens `/pages/cashier/dashboard` (`role: "cashier"` in `/api/notifications/state`) with a reduced sidebar (`Dashboard`, `Warrants`, `Stock Dashboard`, `Invoices`, `Customers`, `Reviews`, `WhatsApp`, `Support`, read-only `Business Settings`). Direct URL probes confirmed **HTTP 403** enforcement on blocked Business Owner pages/APIs, a **302 redirect** enforcing a 30-day cashier warrant edit lock, and **HTTP 402** taking precedence on Stock routes.
5. **Security & Frontend/Backend Consistency Findings (`NETWORK CONFIRMED` / `DIRECTLY OBSERVED`):**  
   - `GET /api/warrants/list` still returns `estimated_credit_revenue_tzs`, `estimated_sms_cost_tzs`, `estimated_profit_tzs`, `warrant_unit_price_tzs`, and `main_wallet_avg_cost_tzs` to the Cashier even when `view_financial_reports = 0` and `show_profit_to_users = 0`.
   - `GET /api/stores/list` returns `200` to the Cashier even though `/pages/business/stores` returns `403`.
   - The Cashier mobile `.bottom-nav` displays a `Credits` link (`/pages/cashier/credits`) that produces `403 Access Denied` when opened.
   - Public verification (`/verify?id={uuid}`) exposes full customer name, customer phone, serial/IMEI, and price without authentication.
   - `/api/notifications/state` returns `/pages/business/...` hrefs to Cashier accounts even when those pages return `403` or `402`.

---

## 2. Deliverable Index

- [discovered-modules.md](./discovered-modules.md) — Complete inventory of all discovered public, Business Owner, and Cashier modules
- [business-owner-investigation.md](./business-owner-investigation.md) — Detailed Business Owner walkthrough
- [cashier-investigation.md](./cashier-investigation.md) — Cashier walkthrough and frontend vs backend authorization matrix
- [screen-and-ui-inventory.md](./screen-and-ui-inventory.md) — Colors, typography, layout structure, sanitized screenshots, and Flutter translation notes
- [business-workflows.md](./business-workflows.md) — End-to-end observed vs write-blocked workflows
- [network-endpoint-inventory.md](./network-endpoint-inventory.md) — Complete observed HTTP/AJAX/page/third-party request catalog
- [authentication-investigation.md](./authentication-investigation.md) — Session cookie, CSRF, role switching, and security headers analysis
- [integrations-investigation.md](./integrations-investigation.md) — Selcom, Bulk SMS, WhatsApp Cloud API, Google Contacts, GA4, and third-party libraries
- [validation-and-error-analysis.md](./validation-and-error-analysis.md) — Form fields, validation rules, HTTP 402/403/302 states, and console/a11y findings
- [unverified-functionality.md](./unverified-functionality.md) — Operations blocked by read-only rules or missing credits/subscriptions
- [outstanding-questions.md](./outstanding-questions.md) — Questions for the backend developer and project owner
- [technical-findings.md](./technical-findings.md) — Consolidated engineering & security findings
- [evidence/](./evidence/) — 14 sanitized PNG screenshots (`01-public-landing.png` .. `14-cashier-403-access-denied.png`)
