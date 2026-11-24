# Authentication & Session Assessment

## 1. Document Scope

This document evaluates the existing authentication, registration, and session mechanisms observed on the eWarrant web platform, and records the open questions regarding the mobile authentication contract.

---

## 2. Observed Web Authentication

### 2.1 Login Form (Web)
- **Observed URL:** `https://ewarrant.co.tz/login`
- **Observed Inputs:**
  - `phone`: User phone number (Tanzanian format).
  - `password`: Password string.
- **Client-Side Behavior:** `login.html` submits via JavaScript `EW.ajax('/api/auth/login', { phone, password })` with `X-CSRF-TOKEN` header.
- **Observed Session Mechanism:** Web authentication is stateful, setting a session cookie (`PHPSESSID`) upon successful login.
- **Evidence Classification:** **Visually Observed** (Screenshot) & **Extracted Frontend Reference** (`login.html`, `app.js`).

---

### 2.2 Registration Form (Web)
- **Observed URL:** `https://ewarrant.co.tz/register`
- **Target Role:** Business Owner registration.
- **Observed Inputs:** Full Name, Phone Number, Business Name, Region, Gender (`Male` | `Female`), Password.
- **Evidence Classification:** **Visually Observed** (Screenshot) & **Extracted Frontend Reference** (`register.php`).
- **Promotional Credits Note:** An extracted prototype template displays "50 Free Credits" on the submit button. This is an **unverified template label** and must not be treated as a verified backend rule without client confirmation.

---

### 2.3 Cashier / Employee Authentication
- Cashiers access the application through the same login interface.
- Cashier accounts are created by Business Owners in the Cashiers management view.
- Cashier sessions are scoped to their assigned store branch(es).
- Specific Cashier permission sets must be established through authorized testing.

---

### 2.4 Logout & Password Reset
- **Logout:** Web links reference `/api/auth/logout`. Destroys server-side session and cookie.
- **Password Reset:** Phone-number based reset form observed at `/forgot-password`.

---

## 3. Mobile Authentication Contract: Unknown / Requires Verification

> [!WARNING]
> The mobile authentication contract is currently **Unknown / Requires Verification**.
> Do not assume JWT, OAuth, API keys, refresh tokens, or a specific mobile login endpoint until the client backend team provides official documentation.

### Open Authentication Questions for Backend Team:

| # | Question | Current Status | Impact on Mobile Implementation |
| :- | :--- | :--- | :--- |
| **Q-A1** | What is the mobile authentication endpoint? | **Unknown / Requires Verification** | Dictates login payload and URL. |
| **Q-A2** | What credential type is issued to mobile clients (Bearer JWT, API Token, or session cookie)? | **Unknown / Requires Verification** | Dictates secure storage and header interceptor configuration. |
| **Q-A3** | If tokens are used, is there a refresh token endpoint and what is token TTL? | **Unknown / Requires Verification** | Dictates silent token rotation logic. |
| **Q-A4** | How does the backend return user identity and role (`business_owner` vs `cashier`) on login? | **Unknown / Requires Verification** | Dictates role-based navigation guards in `GoRouter`. |
| **Q-A5** | How is the assigned store context returned for cashiers upon login? | **Unknown / Requires Verification** | Dictates initial store scope in application state. |
