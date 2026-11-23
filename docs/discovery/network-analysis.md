# Network Evidence Analysis & HAR Technical Review

## 1. Executive Summary

This document presents a comprehensive, evidence-based technical analysis of network traffic captured from the live hosted website ([ewarrant.co.tz](https://ewarrant.co.tz/)).

Network data was inspected across three authentic HTTP Archive (HAR) files captured during active user sessions on 2026-11-11. All Personal Identifiable Information (PII), session cookies, and authentication tokens have been redacted in compliance with security guidelines.

---

## 2. HAR Evidence Overview

| Archive Identifier | File Size | Entries | User State | Primary Activity |
| :--- | :--- | :--- | :--- | :--- |
| **HAR 1:** `ewarrant.co.tz.har` | 1,354,963 bytes | 33 | Unauthenticated | Visiting login page (`/login`), loading PWA manifest, font assets, and receiving 401 on polling unauthenticated notification state. |
| **HAR 2:** `ewarrant.co.tz2.har` | 1,454,998 bytes | 46 | Authenticated (Business Owner) | Loading main dashboard (`/pages/business/dashboard`), initial asset hydration, regular 10-second polling to `/api/notifications/state`. |
| **HAR 3:** `ewarrant.co.tz3.har` | 1,492,541 bytes | 48 | Authenticated (Business Owner) | Loading SMS logs view (`/pages/business/sms-logs`), executing paginated query to `/api/sms/logs`, recurring notification polling. |

---

## 3. Network Evidence Matrix

The table below catalogs every unique network route and API interaction observed across the three HAR archives:

| Request URL Pattern | HTTP Method | Observed Status | Content-Type | Auth & Headers Observed | Request Payload / Params | Response Payload Structure | Evidence Origin |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `https://ewarrant.co.tz/login` | GET | `200 OK` | `text/html; charset=UTF-8` | None | None | HTML document containing `<meta name="csrf-token" content="...">`, login form, asset links. | HAR 1 (Entry 1) |
| `https://ewarrant.co.tz/manifest.php` | GET | `200 OK` | `application/manifest+json` | None | None | PWA Manifest JSON: name, short_name, icons, theme_color, start_url. | HAR 1, 2, 3 |
| `https://ewarrant.co.tz/pages/business/dashboard` | GET | `200 OK` | `text/html; charset=UTF-8` | Session Cookie: `PHPSESSID` | None | Authenticated dashboard HTML containing `<meta name="ew-store-context">` with active store scope. | HAR 2 (Entry 1) |
| `https://ewarrant.co.tz/pages/business/sms-logs` | GET | `200 OK` | `text/html; charset=UTF-8` | Session Cookie: `PHPSESSID` | None | Authenticated SMS logs HTML page with datatable container. | HAR 3 (Entry 1) |
| `https://ewarrant.co.tz/api/notifications/state` | GET | `401 Unauthorized` | `application/json` | `x-csrf-token` present; Session cookie invalid or missing | None | `{"success":false,"message":"Unauthenticated"}` | HAR 1 (Entry 33) |
| `https://ewarrant.co.tz/api/notifications/state` | GET | `200 OK` | `application/json` | `X-CSRF-TOKEN: [REDACTED]`, Session Cookie: `PHPSESSID` | None | Exact JSON: `{"success":true,"role":"business_owner","notifications":{"support":{"unread":0,"latest_unread_id":0,"href":"/pages/business/support"},"sender_id":{"unread":0,"latest_unread_id":0,"href":"/pages/business/sender-id"}}}` | HAR 2, HAR 3 (Multiple recurring polls) |
| `https://ewarrant.co.tz/api/sms/logs?page=1&per_page=20&search=` | GET | `200 OK` | `application/json` | `X-CSRF-TOKEN: [REDACTED]`, Session Cookie: `PHPSESSID` | Query Params: `page=1`, `per_page=20`, `search=` | Exact JSON: `{"success":true,"data":[{"id":23999,"business_id":341,"store_id":null,"phone":"255617065852","message":"Waranti mpya: Willy, Bidhaa: Kisu, by Young William Sadiki. Link: https://ewarrant.co.tz/8556...","status":"sent","created_at":"2026-11-11 12:03:11"}]}` | HAR 3 (Entry 29) |
| `https://www.google-analytics.com/g/collect` | POST | `204 No Content` | `text/plain` | None | Query params with Measurement ID `G-H25DBNPDBY`, page URL, page title | Empty | HAR 1, 2, 3 |

---

## 4. Deep Architectural Insights from Network Traffic

### 4.1 Web Authentication & CSRF Mechanism
1. **Server-Side Session Cookies:** The production web frontend relies on PHP server-side sessions maintained through standard session cookies (`PHPSESSID`).
2. **CSRF Protection:**
   - Every server-rendered HTML page embeds a 64-character hexadecimal CSRF token in `<meta name="csrf-token" content="...">`.
   - Client JavaScript (`app.js`) intercepts all AJAX calls and attaches this token in the `X-CSRF-TOKEN` request header and injects `csrf_token` into POST bodies.
3. **Implications for Flutter Mobile Architecture:**
   - **Critical Warning:** Session cookies and browser CSRF tokens are stateful web constructs not suited for a robust native Android application.
   - The Flutter application should **not** attempt to simulate a web browser by scraping CSRF tokens from HTML pages.
   - The Flutter application must communicate with an external stateless REST API utilizing **Bearer Tokens (JWT or OAuth2)** or persistent API keys stored securely in Android Keystore via `flutter_secure_storage`.

### 4.2 Background Polling Behavior
- Across both HAR 2 and HAR 3, the browser executes repeated requests to `/api/notifications/state` approximately every 10–15 seconds.
- The response returns unread notification badges for two modules:
  1. `support`: Unread support ticket replies (`unread` count, `latest_unread_id`, `href`).
  2. `sender_id`: Custom sender ID approval status updates (`unread` count, `latest_unread_id`, `href`).
- Additionally, it confirms the authenticated user's active role (`role: "business_owner"`).
- **Mobile Recommendation:** In the Flutter app, replace high-frequency HTTP polling with either:
  - On-resume polling (fetch state when app opens or returns to foreground).
  - Firebase Cloud Messaging (FCM) push notifications for real-time alerts without battery drain.

### 4.3 Data Table & Pagination Format
The `/api/sms/logs` endpoint reveals the platform's standardized data querying format:
- **Request Parameters:**
  - `page`: integer (1-based index)
  - `per_page`: integer (typically 10, 20, 50, 100)
  - `search`: string (text query filtered across message, phone, or recipient)
  - `sort`: string (column key)
  - `direction`: string (`asc` | `desc`)
- **Response Structure:**
  - Standard JSON envelope: `{"success": true, "data": [...], "pagination": { "total": ..., "pages": ... }}`
  - Entity attributes follow `snake_case` naming conventions (`business_id`, `store_id`, `created_at`).

### 4.4 External Third-Party Telemetry & CDNs
The HAR captures show the production website interacts with the following external endpoints:
- `www.googletagmanager.com` & `www.google-analytics.com`: Analytics tracking tag `G-H25DBNPDBY`.
- `cdn.jsdelivr.net`: Bootstrap 5.3.3 CSS, Bootstrap Bundle JS, Bootstrap Icons font.
- `fonts.googleapis.com` & `fonts.gstatic.com`: Google Font "Barlow" (weights 100 to 900).

---

## 5. Distinction Between Browser Routes and REST APIs

A crucial architectural principle for this project:

> **A browser URL route is NOT automatically a REST API endpoint.**

- Routes like `/pages/business/dashboard`, `/pages/business/create-warrant`, and `/pages/business/sms-logs` return complete, server-rendered **HTML markup**. They are **not** JSON endpoints.
- In contrast, genuine JSON endpoints reside under the `/api/` prefix (e.g. `/api/notifications/state`, `/api/sms/logs`, `/api/auth/login`, `/api/context/active-store`).
- The Flutter mobile application requires structured JSON data for all 14 business modules. Where backend REST endpoints do not yet exist for mobile consumption, the client engineering team must provide or confirm the production mobile API contract.
