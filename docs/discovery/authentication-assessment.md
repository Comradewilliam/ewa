# Authentication & Session Lifecycle Assessment

## 1. Document Scope

This document evaluates the existing authentication, session management, and security patterns observed on the eWarrant platform, and contrasts the web implementation with the requirements for the native Flutter Android mobile application.

---

## 2. Observed Web Authentication Architecture

### 2.1 Login Workflow
- **Endpoint:** `POST /api/auth/login`
- **Request Format:** JSON (or Form URL Encoded with CSRF token)
- **Input Fields:**
  - `phone`: Mobile phone number string (format: Tanzanian local `07XXXXXXXX` or international `255XXXXXXXXX`).
  - `password`: Plaintext password string.
- **Client Processing (`login.html` & `app.js`):**
  - Submits asynchronously via `EW.ajax('/api/auth/login', { phone, password })`.
  - Attaches `X-CSRF-TOKEN` header and `csrf_token` body parameter.
- **Expected Responses:**
  - *Success (200 OK):*
    ```json
    {
      "success": true,
      "message": "Login successful",
      "redirect": "/pages/business/dashboard"
    }
    ```
    Sets `Set-Cookie: PHPSESSID=...; Path=/; HttpOnly; SameSite=Lax`.
  - *Failure (401 / 400):*
    ```json
    {
      "success": false,
      "message": "Invalid phone number or password"
    }
    ```

### 2.2 Registration Workflow
- **Endpoint:** `POST /api/auth/register`
- **Target Role:** Business Owner accounts only (Cashiers are created internally by Business Owners).
- **Form Fields Observed (`register.php`):**
  - `full_name`: string (e.g. "Young William Sadiki")
  - `phone`: string (e.g. "0712345678")
  - `business_name`: string (e.g. "Willy Mobile Electronics")
  - `business_region`: string (selected from 31 Tanzania regions, e.g. "Dar es Salaam")
  - `business_gender`: string (`Male` | `Female`)
  - `password`: string (minimum 6 characters)
- **Incentive Mechanism:** On successful registration, the account is credited with **50 Free Warrant Credits**.
- **Post-Registration State:** Direct automatic redirect to `/pages/business/dashboard`.

### 2.3 Cashier / Employee Authentication
- Cashiers use the **same** login screen and endpoint (`/api/auth/login`).
- Cashier accounts are provisioned by Business Owners in the Cashiers module (`/pages/business/cashiers`).
- Upon authentication, the backend determines the user role (`role: "cashier"`) and returns the appropriate store scope in the user session.
- If a cashier is assigned to a single store, their store filter is locked to that branch; if assigned to multiple stores, they can toggle between their allowed stores.

### 2.4 Password Reset Workflow
- **Entry Point:** `/forgot-password`
- **Mechanism:** Observed on the hosted site as a phone-number based reset form. Sends a temporary recovery code or OTP via SMS to the registered phone number.

### 2.5 Logout Workflow
- **Endpoint:** `GET /api/auth/logout` or `POST /api/auth/logout`
- Destroys server-side session and clears `PHPSESSID` cookie, redirecting user to `/login`.

---

## 3. Web vs. Mobile Authentication Comparison

| Aspect | Web Platform (Observed) | Flutter Android Application (Target) |
| :--- | :--- | :--- |
| **Authentication State** | Stateful session cookie (`PHPSESSID`) | Stateless Bearer Token (`JWT` / Access + Refresh Tokens) |
| **CSRF Protection** | `<meta name="csrf-token">` header | Not required for stateless mobile APIs; protected via OS-level sandbox & TLS |
| **Credential Storage** | Browser cookie jar (HttpOnly) | Hardware-backed keystore (`flutter_secure_storage`) |
| **Session Lifetime** | Browser session timeout / cookie expiry | Long-lived refresh token with silent token rotation |
| **Quick Re-entry** | Browser password autofill | Android Biometric Authentication (Fingerprint / Face Unlock) |
| **Network Interception** | Browser fetch / XHR | Custom Dio `AuthInterceptor` auto-injecting `Authorization: Bearer <token>` |
| **Unauthorized Handling (401)** | Full page redirect to `/login` | Automatic token refresh or silent route redirect to Login screen |

---

## 4. Mobile Authentication Design Recommendation

```mermaid
sequenceDiagram
    autonumber
    actor User as Merchant / Cashier
    participant App as Flutter Mobile App
    participant Storage as Android Keystore
    participant Backend as eWarrant API Server

    User->>App: Opens App
    App->>Storage: Read Stored Tokens
    alt Tokens Exist & Valid
        App->>Backend: GET /api/context/me (or /api/notifications/state)
        Backend-->>App: 200 OK (User Profile & Store Context)
        App->>User: Display Dashboard
    else Token Expired but Refresh Token Present
        App->>Backend: POST /api/auth/refresh (refreshToken)
        alt Refresh Succeeded
            Backend-->>App: 200 OK (New accessToken & refreshToken)
            App->>Storage: Write New Tokens
            App->>User: Display Dashboard
        else Refresh Failed
            App->>User: Prompt Login / Biometrics
        end
    else No Tokens
        App->>User: Display Login Screen
        User->>App: Input Phone & Password
        App->>Backend: POST /api/auth/login { phone, password }
        Backend-->>App: 200 OK { token, refreshToken, user, store_context }
        App->>Storage: Store Secure Tokens
        App->>User: Display Dashboard
    end
```

---

## 5. Critical Verification Questions for Backend Team

1. **Mobile Token Format:** Will the production backend issue standard JWT Bearer tokens for mobile clients, or will mobile sessions use API keys?
2. **Refresh Token Flow:** What is the refresh token endpoint and token expiration TTL?
3. **Multi-Device Concurrency:** Can a merchant stay logged in on both the desktop browser and the Android app simultaneously without session invalidation?
4. **Cashier Permissions Payload:** Does the login response include explicit permission flags (e.g. `can_create_warrant`, `can_view_stock`), or is authorization determined implicitly by role?
