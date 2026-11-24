# Roles & Permissions Architecture Matrix

## 1. Document Scope

This document details the user roles, access control boundaries, and permission models identified on the eWarrant platform.

---

## 2. Confirmed Application User Roles

The confirmed authenticated application users are:

1. **Business Owners:**
   - The primary merchant account holders.
   - Have **full business access** across all business modules, financial reports, credit management, staff provisioning, store settings, and messaging.
2. **Cashiers / Employees:**
   - Optional counter staff accounts provisioned by the Business Owner.
   - Assigned to one or more store branches.
   - Specific permissions must be established through authorized testing.

### Public Service Distinction
- **Public Warranty Verification:** Public consumers and warranty verification agents are **not** authenticated application users.
- Public warranty verification is an unauthenticated public service provided via clean verification URLs (`https://ewarrant.co.tz/{hash_code}`) or in-app QR scanning. No customer account or customer login is required.

---

## 3. Frontend Menu Visibility vs. Backend-Enforced Authorization

> [!IMPORTANT]
> A distinction must be maintained between **frontend menu visibility** (hiding navigation links in HTML/UI) and **backend-enforced authorization** (server-side permission checks rejecting unauthorized API requests).

| Module / Capability | Public (Unauthenticated) | Cashier / Employee | Business Owner | Evidence Classification & Status |
| :--- | :---: | :---: | :---: | :--- |
| **Verify Public Warranty QR** | ✅ | ✅ | ✅ | **Visually Observed / HAR Confirmed** (Public service). |
| **Login via Phone Number** | ❌ | ✅ | ✅ | **Visually Observed** (Unified login view). |
| **Business Owner Registration**| ❌ | ❌ | ✅ | **Visually Observed** (Registers owners only). |
| **Executive Dashboard** | ❌ | ✅ *(Branch Scoped)* | ✅ *(Global & Branch)* | **Visually Observed** (Store context in `app.js`). |
| **Issue New Warranty** | ❌ | ✅ | ✅ | **Visually Observed** (Core counter capability). |
| **View Warranties List** | ❌ | ✅ *(Assigned Branch)* | ✅ *(All Branches)* | **Visually Observed** (Store filtering in UI). |
| **Stock Dashboard (Overview)** | ❌ | ⚠️ *(Requires Verification)* | ✅ | **Unknown / Requires Verification** (Cashier stock access to be tested). |
| **Stock Adjustments** | ❌ | ⚠️ *(Requires Verification)* | ✅ | **Unknown / Requires Verification** (Backend authorization rule unknown). |
| **Record Quick Sale** | ❌ | ✅ | ✅ | **Visually Observed** (Available from dashboard). |
| **Invoices Directory** | ❌ | ✅ | ✅ | **Visually Observed** (Listed in navigation). |
| **Customer Directory** | ❌ | ✅ *(Search & Add)* | ✅ *(Full Directory)* | **Visually Observed** (Auto-adds on warrant issue). |
| **Google Contacts Sync** | ❌ | ❌ | ✅ | **Inferred** (Administrative capability). |
| **Customer Reviews Feed** | ❌ | ⚠️ *(Requires Verification)* | ✅ | **Visually Observed** (Reviews menu item). |
| **Manage Stores / Branches** | ❌ | ❌ | ✅ | **Visually Observed** (Business Owner exclusive). |
| **Manage Cashiers** | ❌ | ❌ | ✅ | **Visually Observed** (Business Owner exclusive). |
| **Bulk SMS Campaigns** | ❌ | ❌ | ✅ | **Visually Observed** (Owner marketing tool). |
| **Request Custom Sender ID** | ❌ | ❌ | ✅ | **Visually Observed** (Requires business documents). |
| **View SMS Logs** | ❌ | ⚠️ *(Requires Verification)* | ✅ | **HAR Confirmed** (Active endpoint). |
| **WhatsApp Cloud API Config** | ❌ | ❌ | ✅ | **Visually Observed** (Integration settings). |
| **Buy Warrant / SMS Credits** | ❌ | ❌ | ✅ | **Visually Observed** (Financial purchasing). |
| **Financial & Sales Reports** | ❌ | ❌ | ✅ | **Visually Observed** (Sensitive business revenue). |
| **Business Profile & Settings**| ❌ | ❌ | ✅ | **Visually Observed** (Business settings). |
| **Warranty Terms & Durations** | ❌ | ❌ | ✅ | **Visually Observed** (Terms configuration). |

---

## 4. Multi-Store Branch Scoping Logic

Extracted client-side JavaScript (`app.js`, lines 164–263) reveals the observed frontend store scoping rules:

1. **Single-Store Cashier:** When a Cashier is assigned to exactly one branch (`stores.length === 1`), the branch selector dropdown is **disabled and locked**. All transactions default to that store.
2. **Multi-Store Cashier:** When a Cashier is assigned to multiple branches, the selector provides an "All my stores" option or allows switching between permitted branches.
3. **Business Owner:** Always has full multi-store visibility with an "All stores" option and the ability to switch between any branch.
4. **Backend Enforcement:** The actual server-side validation ensuring a cashier cannot submit records for unauthorized stores must be validated through authorized testing.
