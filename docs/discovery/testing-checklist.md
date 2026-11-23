# Authorized Manual Testing Checklist

## 1. Document Scope

This checklist is provided for the **Project Owner** to validate authenticated workflows on the live hosted eWarrant platform ([ewarrant.co.tz](https://ewarrant.co.tz/)) using an authorized test merchant account.

Execution of these tests will provide verified evidence of authenticated API contracts, multi-branch behaviors, and cashier permissions without risking production business disruption.

---

## 2. Test Execution Guidelines

> [!IMPORTANT]
> - Use a dedicated test business account. Do **not** test using a live client production merchant account.
> - Open browser Developer Tools (F12) -> **Network** tab before starting.
> - Filter Network tab by `Fetch/XHR` to record exact API request URLs, headers, and JSON responses.
> - Export a fresh HAR file upon completing the checklist and store it securely in reference storage.

---

## 3. Step-by-Step Testing Checklist

### Section A: Authentication & Session Lifecycle
- [ ] **TC-01: Business Owner Login**
  - Navigate to `https://ewarrant.co.tz/login`.
  - Enter test Business Owner phone number and password.
  - *Verify:* Submits to `/api/auth/login`. Successful response redirects to `/pages/business/dashboard`. Note response JSON headers and cookies.
- [ ] **TC-02: Cashier Login**
  - Logout and log in using test Cashier phone number and password.
  - *Verify:* Redirects to Dashboard. Note whether `role: "cashier"` is returned and which menu items are hidden.
- [ ] **TC-03: Session Expiry / 401 Handling**
  - In DevTools Application tab, delete the `PHPSESSID` cookie.
  - Refresh or trigger an AJAX call.
  - *Verify:* System redirects to `/login` with an unauthenticated alert.

---

### Section B: Multi-Store Branch Operations
- [ ] **TC-04: Multi-Store Switcher (Owner)**
  - Log in as Business Owner (with 2+ configured stores).
  - Use store switcher dropdown to switch from "All stores" to "Store Branch 1".
  - *Verify:* Request to `/api/context/active-store { scope: 1 }`. Verify all dashboard metrics update to reflect Branch 1 only.
- [ ] **TC-05: Store Scope Lock (Single-Store Cashier)**
  - Log in as Cashier assigned to Store 1 only.
  - *Verify:* Store selector dropdown is disabled or locked. Transactions are strictly scoped to Store 1.
- [ ] **TC-06: Store Scope Toggle (Multi-Store Cashier)**
  - Log in as Cashier assigned to Store 1 and Store 2.
  - *Verify:* Cashier can toggle only between Store 1 and Store 2.

---

### Section C: Warranty Lifecycle
- [ ] **TC-07: Product Auto-Search**
  - Navigate to `https://ewarrant.co.tz/pages/business/create-warrant`.
  - In "Product Name", type 2 characters (e.g. `ip` or `sa`).
  - *Verify:* Network tab shows request to `/api/products/search?q=...`. Autocomplete dropdown renders matches with prices.
- [ ] **TC-08: Customer Auto-Search**
  - In "Customer Phone", enter test phone number.
  - *Verify:* Query to `/api/customers/search?q=...`. Auto-populates existing customer name and region.
- [ ] **TC-09: Warranty Issuance & Credit Deduction**
  - Complete form with dummy product, test serial number (`TEST-SN-001`), and test phone number.
  - Submit "Issue Warranty".
  - *Verify:* Submits to `/api/warrants/create`. Credit balance decrements by 1. Returns public warranty certificate link.
- [ ] **TC-10: Public QR Certificate Verification**
  - Open the generated public warranty link in a private/incognito browser window.
  - *Verify:* Public certificate displays business branding, serial number, active status badge, and terms.
- [ ] **TC-11: Zero-Credit Prevention**
  - If test account has 0 credits, attempt to issue warranty.
  - *Verify:* Zero-credits modal (`#zeroCreditsModal`) triggers and blocks transaction.

---

### Section D: Stock & Inventory
- [ ] **TC-12: Stock Dashboard & Item Adjustment**
  - Navigate to `https://ewarrant.co.tz/pages/business/stock-dashboard`.
  - Perform a test "Stock In" or "Stock Out" adjustment.
  - *Verify:* Inspect the exact API endpoint called, request payload, and response format.

---

### Section E: Communications & Billing
- [ ] **TC-13: SMS Log Verification**
  - Navigate to `https://ewarrant.co.tz/pages/business/sms-logs`.
  - *Verify:* Verify that the warranty issued in TC-09 logged an automated SMS dispatch record.
- [ ] **TC-14: Credit Purchase Prompt**
  - Navigate to `https://ewarrant.co.tz/pages/business/credits`.
  - Click to purchase a credit package.
  - *Verify:* Note whether payment initiates a mobile money push prompt (USSD/STK), redirects to an external payment gateway, or displays bank details.
