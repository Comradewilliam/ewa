# Official eWarrant API Overview

**Project:** eWarrant Native Android Application (Flutter)  
**Official Documentation URL:** `https://ewarrant.co.tz/api/v1/docs`  
**OpenAPI Specification URL:** `https://ewarrant.co.tz/api/v1/openapi`  
**Audit Date:** 2026-12-11 (updated 2026-12-12 with live Swagger UI browser inspection)  
**Audit Scope:** Read-only documentation and specification inspection (no API requests executed; no `Try It Out` operations invoked).

> [!NOTE]
> **Inspection Method Note:** On 2026-12-11, the linked OpenAPI YAML specification (`https://ewarrant.co.tz/api/v1/openapi`) was saved outside the repository (`../ewa-reference/ewarrant-openapi.yaml`, 29,506 bytes). On 2026-12-12, the Antigravity Browser Subagent directly inspected the live Swagger UI page (`https://ewarrant.co.tz/api/v1/docs`) read-only via Chrome DevTools, confirming `Swagger UI 5.36.0` (`OAS 3.1`), `tryItOutEnabled: false`, `persistAuthorization: false`, the `bearerAuth (http, Bearer)` Authorize modal, `0` console errors, and all **19 tags / 31 operations** rendered without executing any API or health requests.

---

## 1. Documentation Format & Metadata

| Property | Documented Value |
|---|---|
| **API Title** | `eWarrant Mobile API` |
| **API Version** | `1.0.0` |
| **Specification Standard** | OpenAPI `3.1.0` |
| **Interactive Explorer** | Swagger UI (`swagger-ui-dist@5`, runtime `5.36.0`, `docExpansion: 'list'`, `filter: true`, `persistAuthorization: false`, `tryItOutEnabled: false`) |
| **Downloadable Spec Format** | YAML (`ewarrant-openapi.yaml` at `/api/v1/openapi`, 29,506 bytes) |
| **Production Base URL** | `https://ewarrant.co.tz/api/v1` (`description: Production`) |
| **Staging / Sandbox URL** | **Not documented** in the OpenAPI `servers` list |
| **Contact** | `eWarrant Support` — `https://ewarrant.co.tz` |
| **Review Copy Saved Outside Git** | `../ewa-reference/ewarrant-openapi.yaml` (version `1.0.0`, downloaded `2026-12-11`) |

---

## 2. Global API Design Conventions (`OFFICIALLY DOCUMENTED`)

1. **Authoritative Backend Enforcement:**  
   The OpenAPI description states: *"The backend remains authoritative for tenant, role, permission, subscription, credit, stock and store scope."*
2. **Global Authentication Scheme:**  
   Root-level `security: [{ bearerAuth: [] }]` applies to all operations unless explicitly overridden with `security: []` (`/health`, `/auth/login`, `/auth/refresh`).
   - Scheme: `http` / `bearer` (`bearerFormat: eWarrant access token`).
   - Access tokens expire after **15 minutes**; refresh tokens **rotate** after every successful refresh.
3. **Standardized Response Envelopes:**  
   - **Success:** `{ "success": true, "data": <payload>, "meta": { "request_id": "<32-hex>", "server_time": "<date-time>" } }`
   - **Error:** `{ "success": false, "error": { "code": "<string>", "message": "<string>", "fields": { ... } }, "meta": { "request_id": "<32-hex>", "server_time": "<date-time>" } }`
   - Error hygiene policy: *"Provider names, credentials and internal exceptions are never returned to clients."*
4. **Required Mutation Idempotency:**  
   All four resource-creation endpoints (`POST /warrants`, `POST /stock/receipts`, `POST /sales`, `POST /invoices`) require an `Idempotency-Key` UUID header. Reusing an idempotency key with a different request body returns `409 Conflict` (`IdempotencyConflict`).
5. **Hybrid Web Handoff (`POST /auth/web-session`):**  
   In addition to native JSON endpoints, the API provides a two-minute, single-use browser handoff endpoint covering **40 named web modules** (`dashboard`, `warrants`, `view-warrant`, `credits`, `subscriptions`, `stores`, `cashiers`, `public-profile`, `support`, `whatsapp`, `sender-id`, etc.).

---

## 3. Inventory Summary

- **Total OpenAPI Tags:** `19` (`Service`, `Authentication`, `Context`, `Dashboard`, `Warrants`, `Suggestions`, `Customers`, `Stock`, `Sales`, `Invoices`, `Purchases`, `Returns`, `Notifications`, `Credits`, `Subscriptions`, `SMS`, `Reports`, `Support`, `Finance`)
- **Total Distinct Paths:** `28`
- **Total HTTP Operations:** `31` (`21 GET`, `9 POST`, `1 PUT`)
- **Public (`security: []`) Operations:** `3` (`GET /health`, `POST /auth/login`, `POST /auth/refresh`)
- **Authenticated (`bearerAuth`) Operations:** `28`
- **File Upload / Binary Download Endpoints:** **0** documented in `/api/v1`

---

## 4. Related Audit Deliverables

- [complete-endpoint-inventory.md](./complete-endpoint-inventory.md) — All 31 documented operations with parameters, schemas, and statuses
- [authentication-and-security.md](./authentication-and-security.md) — Token lifecycle, security review, and undocumented auth areas
- [request-response-schemas.md](./request-response-schemas.md) — Envelopes, components, enums, and schema gaps
- [business-module-api-mapping.md](./business-module-api-mapping.md) — Mapping across 22 business areas
- [har-to-official-api-comparison.md](./har-to-official-api-comparison.md) — Comparison against HAR captures and prior discovery
- [flutter-integration-readiness.md](./flutter-integration-readiness.md) — Mobile architecture impact and readiness assessment
- [missing-api-capabilities.md](./missing-api-capabilities.md) — Gaps between web/mobile requirements and `/api/v1`
- [client-technical-questions.md](./client-technical-questions.md) — Clarifications required from the client/backend team
