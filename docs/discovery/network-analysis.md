# Network Evidence Analysis & HAR Technical Review

## 1. Executive Summary

This document presents a technical analysis of network traffic captured from the live hosted website ([ewarrant.co.tz](https://ewarrant.co.tz/)).

Network traffic was inspected across three authentic HTTP Archive (HAR) files recorded on 2026-11-11. All Personal Identifiable Information (PII), customer data, merchant phone numbers, and session cookies have been redacted.

---

## 2. HAR Evidence Overview

| Archive Identifier | File Size | Entries | User State | Primary Activity |
| :--- | :--- | :--- | :--- | :--- |
| **HAR 1:** `ewarrant.co.tz.har` | 1,354,963 bytes | 33 | Unauthenticated | Loading login page (`/login`), PWA manifest, font assets, and receiving 401 on polling unauthenticated notification state. |
| **HAR 2:** `ewarrant.co.tz2.har` | 1,454,998 bytes | 46 | Authenticated (Business Owner) | Loading main dashboard (`/pages/business/dashboard`), recurring background polls to `/api/notifications/state`. |
| **HAR 3:** `ewarrant.co.tz3.har` | 1,492,541 bytes | 48 | Authenticated (Business Owner) | Loading SMS logs view (`/pages/business/sms-logs`), executing paginated query to `/api/sms/logs`, recurring notification polling. |

---

## 3. HAR-Confirmed JSON Endpoints

HAR evidence directly confirms two active JSON endpoints on the production platform:

### 3.1 Endpoint 1: `GET /api/notifications/state`
- **Observed HTTP Method:** `GET`
- **Observed Status:** `401 Unauthorized` (when unauthenticated in HAR 1); `200 OK` (when authenticated in HAR 2 and HAR 3).
- **Request Headers (Authenticated):**
  - `Accept: application/json`
  - `X-CSRF-TOKEN: [REDACTED_CSRF_TOKEN]`
  - `Cookie: PHPSESSID=[REDACTED_SESSION_ID]`
- **Verified Response Payload (200 OK):**
  ```json
  {
    "success": true,
    "role": "business_owner",
    "notifications": {
      "support": {
        "unread": 0,
        "latest_unread_id": 0,
        "href": "/pages/business/support"
      },
      "sender_id": {
        "unread": 0,
        "latest_unread_id": 0,
        "href": "/pages/business/sender-id"
      }
    }
  }
  ```
- **Observed Behavior:** Polled repeatedly by the client-side JavaScript every ~10 to 15 seconds. Returns unread notification indicators and confirms active user role.

---

### 3.2 Endpoint 2: `GET /api/sms/logs`
- **Observed HTTP Method:** `GET`
- **Observed Status:** `200 OK` (HAR 3)
- **Request URL with Query Parameters:** `https://ewarrant.co.tz/api/sms/logs?page=1&per_page=20&search=`
- **Request Headers:**
  - `Accept: application/json`
  - `X-CSRF-TOKEN: [REDACTED_CSRF_TOKEN]`
  - `Cookie: PHPSESSID=[REDACTED_SESSION_ID]`
- **Verified Response Payload Structure (PII Redacted):**
  ```json
  {
    "success": true,
    "data": [
      {
        "id": 23999,
        "business_id": 341,
        "store_id": null,
        "phone": "[REDACTED_PHONE]",
        "message": "Waranti mpya: [REDACTED_NAME], Bidhaa: [REDACTED_PRODUCT], by [REDACTED_MERCHANT]. Link: https://ewarrant.co.tz/[REDACTED_HASH]",
        "status": "sent",
        "created_at": "2026-11-11 12:03:11"
      }
    ]
  }
  ```
- **Important Note on Response Structure:** The captured production response contains the top-level `success` flag and a `data` array of message objects. **No separate pagination envelope was captured in the HAR response.**

---

## 4. Audit of All Mentioned API Endpoints

The table below classifies every endpoint mentioned across frontend scripts, templates, and documentation against verified evidence:

| Endpoint Path | Mention Origin | HTTP Method | Evidence Classification | Status & Verification Requirement |
| :--- | :--- | :--- | :--- | :--- |
| `/api/notifications/state` | HAR 1, 2, 3 & `app.js` | GET | **HAR Confirmed** | Verified active production endpoint. |
| `/api/sms/logs` | HAR 3 & `app.js` | GET | **HAR Confirmed** | Verified active production endpoint. |
| `/api/auth/login` | `login.html`, `app.js` | POST | **Extracted Frontend Reference** | Unverified against backend. Request/response format unknown. |
| `/api/auth/register` | `register.php` (template) | POST | **Extracted Frontend Reference** | Unverified against backend. Exact mobile contract unknown. |
| `/api/auth/logout` | `app.js`, nav links | GET / POST | **Extracted Frontend Reference** | Unverified against backend. Web uses session destruction. |
| `/api/context/active-store`| `app.js` (store switcher) | POST | **Extracted Frontend Reference** | Unverified against backend. Used on web to set store scope. |
| `/api/products/search` | `app.js` (autocomplete) | GET / POST | **Extracted Frontend Reference** | Unverified against backend. Search parameters and response schema unknown. |
| `/api/customers/search` | `app.js` (autocomplete) | GET / POST | **Extracted Frontend Reference** | Unverified against backend. Search parameters and response schema unknown. |
| `/api/warrants/create` | `create-warrant.php` | POST | **Extracted Frontend Reference** | Unverified against backend. Payload structure and validation rules unknown. |
| `/api/imports/preview` | `import-wizard.js` | POST | **Extracted Frontend Reference** | Unverified against backend. File upload schema unknown. |
| `/api/v1/auth/token` | Architecture proposal | POST | **Unknown / Requires Verification** | Mobile token authentication contract must be provided by backend team. |

---

## 5. Distinction Between Browser Routes and REST APIs

> **Critical Discovery Principle:** A browser URL route is NOT automatically a REST API endpoint.

- Routes like `/pages/business/dashboard`, `/pages/business/create-warrant`, and `/pages/business/sms-logs` return complete, server-rendered **HTML documents**. They are **not** JSON endpoints.
- Web authentication uses stateful cookies (`PHPSESSID`) and page-embedded CSRF tokens (`<meta name="csrf-token">`).
- The native Flutter Android application requires pure JSON REST endpoints. The official mobile API contract must be supplied by the client engineering team.
