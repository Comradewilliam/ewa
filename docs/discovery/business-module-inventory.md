# Business Module Inventory — eWarrant Platform

## 1. Executive Summary

This document details the **14 core business modules** identified on the eWarrant platform.

Each module is defined by its:
- Business Objective
- Observed Functionality & Workflows
- Observed Data Attributes
- User Role Access Rules
- Evidence Classification using the 6 standardized project classes
- Open Technical Inquiries

---

## 2. Confirmed Project Business Requirements

1. **Native Android Application:** Built using Flutter (Dart 3.x).
2. **Authenticated Users:** Business Owners and Cashiers / Employees.
3. **Backend & Database:** Reuses the existing production eWarrant backend and shared database. Existing website accounts must work in the app.
4. **Mandatory Internet:** Internet connectivity is required at all times. No offline database synchronization is supported.
5. **Business Scope:** All relevant existing website business functionalities are intended to be supported in the app.
6. **No Separate Customer App:** No customer login application is required.
7. **Public Warranty Verification:** Unauthenticated public warranty verification remains accessible via QR code / web verification.
8. **Owner Authority:** Business Owners have full business access across all modules.
9. **Optional Cashiers:** Cashiers are optional staff members with assigned store permissions.

---

## 3. Business Modules Matrix

```mermaid
flowchart TD
    subgraph Core["Core Operations"]
        M1["M01: Authentication & Session"]
        M2["M02: Dashboard & Intelligence"]
        M3["M03: Warranty Lifecycle"]
        M4["M04: Public QR Verification"]
    end

    subgraph Commerce["Inventory & Commerce"]
        M5["M05: Stock & Inventory"]
        M6["M06: Sales & Invoicing"]
        M7["M07: Customer CRM"]
    end

    subgraph Staff["Multi-Store & Staff"]
        M8["M08: Multi-Store & Branches"]
        M9["M09: Cashiers & Staff"]
    end

    subgraph Messaging["Communications"]
        M10["M10: Bulk SMS Engine"]
        M11["M11: WhatsApp Cloud API"]
    end

    subgraph Governance["Finances & Governance"]
        M12["M12: Credits & Subscriptions"]
        M13["M13: Reports & Analytics"]
        M14["M14: Settings & Terms"]
    end

    M1 --> M2
    M2 --> M3
    M3 --> M4
    M3 --> M5
    M3 --> M6
    M3 --> M7
    M8 --> M3
    M9 --> M3
    M10 --> M3
    M11 --> M3
    M12 --> M3
    M13 --> M2
    M14 --> M3
```

---

## 4. Module Specifications

### Module 01: Authentication & Session Management
- **Objective:** Authenticate Business Owners and Cashiers to access their business account.
- **Observed Workflows:**
  - Web login with phone number and password (`/login`).
  - Business Owner registration (`/register`).
  - Forgot password request via phone number (`/forgot-password`).
  - Session termination (`/api/auth/logout`).
- **Observed Attributes:** Phone number, Password, Full Name, Business Name, Region, Role (`business_owner` | `cashier`).
- **Role Permissions:** Business Owner & Cashier.
- **Evidence Classification:** **Visually Observed** (Screenshots) & **Extracted Frontend Reference** (`login.html`, `app.js`).
- **Open Inquiries:** Mobile authentication contract (JWT vs API Key vs Session Token) is **Unknown / Requires Verification**.

---

### Module 02: Dashboard & Executive Intelligence
- **Objective:** Summarize business performance, warranty volume, and sales across stores.
- **Observed Workflows:**
  - Date range filtering (`Today`, `Yesterday`, `This Month`, `Last Month`, `This Year`, `All Time`, Custom).
  - Store branch scoping (`All stores` or specific store ID).
  - Key metrics: Active Warrants, Recorded Sales, Issued Warrants, Remaining Credits.
  - Financial summary breakdown.
  - Zero-credit alert dialog triggers when balance is 0.
- **Observed Attributes:** Active warrant count, today's sales (TZS), credit balance, recent transactions.
- **Role Permissions:** Business Owner sees global or branch data; Cashier sees branch-scoped data.
- **Evidence Classification:** **Visually Observed** (Screenshots 33, 34, 35) & **HAR Confirmed** (HAR 2).

---

### Module 03: Warranty Lifecycle Management
- **Objective:** Issue, track, search, and verify digital warranty certificates.
- **Observed Workflows:**
  - Warranty issuance form (`/pages/business/create-warrant`).
  - Product catalog autocomplete and price lookup.
  - Customer phone autocomplete and profile linkage.
  - Camera optical scanning for serial numbers and IMEI codes.
  - One warrant credit deducted per issuance.
  - Automated SMS notification dispatched with certificate link.
  - Warranty directory browsing, search, and status filtering (`Active`, `Expired`, `Void`).
- **Observed Attributes:** Certificate No, Hash Code, Product Name, Price (TZS), Quantity, Serial Number / IMEI, Customer Name, Customer Phone, Customer Region, Issue Date, Expiry Date, Warranty Period, Terms.
- **Role Permissions:** Both Business Owners and Cashiers can issue and view warranties.
- **Evidence Classification:** **Visually Observed** (Screenshots 32, 33) & **Extracted Frontend Reference** (`create-warrant.php`, `app.js`).

---

### Module 04: Public QR Warranty Verification
- **Objective:** Enable consumers and verification agents to validate warranty authenticity without an account.
- **Observed Workflows:**
  - Access via short link URL (`https://ewarrant.co.tz/{hash_code}`) or QR code scan.
  - Displays certificate details: merchant branding, product name, serial/IMEI, customer name/phone, validity dates, active status badge, and warranty terms.
  - Allows customer to submit a review/rating.
- **Observed Attributes:** Hash Code, Business Name, Product Name, Serial/IMEI, Customer Name, Issue Date, Expiry Date, Status (`Active`, `Expired`), Terms text.
- **Role Permissions:** **Public Unauthenticated Service** (Not an authenticated application role).
- **Evidence Classification:** **Visually Observed** (Screenshot) & **HAR Confirmed** (HAR 3 short link).

---

### Module 05: Stock & Inventory Management
- **Objective:** Monitor product inventory levels and track stock across branches.
- **Observed Workflows:**
  - Stock Dashboard view (`/pages/business/stock-dashboard`).
  - Product catalog with stock counts per store.
  - Low stock warning indicators.
  - Barcode search for items.
  - Stock adjustment controls.
- **Observed Attributes:** Product ID, SKU/Barcode, Product Name, Category, Price, Current Stock Qty, Store ID.
- **Role Permissions:** Business Owner has full management; Cashier access requires live testing verification.
- **Evidence Classification:** **Visually Observed** (Screenshot 30) & **Extracted Frontend Reference** (`dashboard.html`).

---

### Module 06: Sales & Invoicing
- **Objective:** Record point-of-sale transactions and generate invoices/receipts.
- **Observed Workflows:**
  - Quick sale recording modal (`/pages/business/sales?quick_sale=1`).
  - Invoice directory (`/pages/business/invoices`).
  - Payment status tracking (`Paid`, `Pending`, `Partial`).
  - PDF receipt generation.
- **Observed Attributes:** Invoice ID, Customer ID, Store ID, Items, Total Amount (TZS), Payment Method, Payment Status, Date.
- **Role Permissions:** Both Business Owners and Cashiers can record sales.
- **Evidence Classification:** **Visually Observed** (Screenshot 31).

---

### Module 07: Customer Relationship Management (CRM)
- **Objective:** Maintain a customer directory linked to sales and warranties.
- **Observed Workflows:**
  - Customer directory browsing and search (`/pages/business/customers`).
  - Automatic customer profile creation or update upon warrant issuance.
  - Customer profile detail view showing warranty history.
  - Google Contacts import view (`/pages/business/google-contacts`).
- **Observed Attributes:** Customer ID, Full Name, Phone Number, Region, Notes, Total Warrants, Total Spent (TZS).
- **Role Permissions:** Business Owners have full access; Cashiers can search and add customers during transactions.
- **Evidence Classification:** **Visually Observed** (Screenshots 28, 29).

---

### Module 08: Multi-Store & Branch Operations
- **Objective:** Manage multiple physical store branches under a single merchant umbrella.
- **Observed Workflows:**
  - Store listing and branch configuration (`/pages/business/stores`).
  - Active store switcher affecting data queries across the platform (`/api/context/active-store`).
- **Observed Attributes:** Store ID, Business ID, Store Name, Address, Region, Contact Phone, Status.
- **Role Permissions:** Business Owner only.
- **Evidence Classification:** **Visually Observed** (Screenshot 11) & **Extracted Frontend Reference** (`app.js`).

---

### Module 09: Cashiers & Staff Management
- **Objective:** Manage staff accounts for counter operations.
- **Observed Workflows:**
  - Cashier account creation (`/pages/business/cashiers`).
  - Store branch assignment (single store or multiple stores).
  - Status toggles (`Active`, `Suspended`).
- **Observed Attributes:** Cashier ID, Name, Phone Number, Assigned Stores, Status, Created Date.
- **Role Permissions:** Business Owner only.
- **Evidence Classification:** **Visually Observed** (Screenshot 24) & **Client Confirmed** (Cashiers are optional).

---

### Module 10: Bulk SMS Communications
- **Objective:** Send broadcast SMS campaigns and automated warranty dispatch notices.
- **Observed Workflows:**
  - Campaign composer with audience selector (`/pages/business/sms`).
  - SMS template management (`/pages/business/sms-templates`).
  - Alphanumeric Sender ID request form (`/pages/business/sender-id`).
  - Live dispatch logs with delivery status (`/pages/business/sms-logs`).
- **Observed Attributes:** SMS Log ID, Phone Number, Message Body, Purpose (`Warrant`, `Broadcast`), Status (`sent`, `failed`), Timestamp.
- **Role Permissions:** Business Owner only (Cashiers trigger automated warranty SMS only).
- **Evidence Classification:** **Visually Observed** (Screenshots 1, 2, 3, 23) & **HAR Confirmed** (`/api/sms/logs` in HAR 3).

---

### Module 11: WhatsApp Cloud API Integration
- **Objective:** Deliver digital warranty links via WhatsApp business messaging.
- **Observed Workflows:**
  - WhatsApp Cloud API connection status card (`/pages/business/whatsapp`).
  - Automated message dispatch toggles.
- **Observed Attributes:** Account status, connected number, template toggles.
- **Role Permissions:** Business Owner only.
- **Evidence Classification:** **Visually Observed** (Screenshot 22).

---

### Module 12: Credits, Billing & Subscriptions
- **Objective:** Manage Warrant and SMS credit quotas and purchase credit packages.
- **Observed Workflows:**
  - Credit balance display across the platform.
  - Buy Warrant Credits top-up (`/pages/business/credits`).
  - Package comparison table (`/pages/business/subscriptions`).
  - Payment history ledger (`#ew-payment-history`).
  - Zero-credits blocking modal (`#zeroCreditsModal`).
- **Observed Attributes:** Credit Balance, Package ID, Package Name, Price (TZS), Payment Status, Timestamp.
- **Role Permissions:** Business Owner only.
- **Evidence Classification:** **Visually Observed** (Screenshots 16, 17, 18, 19).

---

### Module 13: Financials, Analytics & Reporting
- **Objective:** Provide sales analytics and historical reporting.
- **Observed Workflows:**
  - Warranty issuance trends and expiration projections (`/pages/business/reports`).
  - Sales totals and store comparisons.
  - Payment ledger.
- **Observed Attributes:** Aggregated sales volume, date ranges, branch comparisons.
- **Role Permissions:** Business Owner only.
- **Evidence Classification:** **Visually Observed** (Screenshots 13, 14, 15).

---

### Module 14: Settings, Terms & Governance
- **Objective:** Configure business profile, warranty periods, and legal terms.
- **Observed Workflows:**
  - Business profile and logo configuration (`/pages/business/profile`).
  - Warranty duration definitions (`/pages/business/warrant-periods`).
  - Warranty Terms & legal disclaimers editor (`/pages/business/terms`).
  - Public Profile settings (`/pages/business/public-profile`).
  - Help & Support view (`/pages/business/support`).
  - Activity audit log (`/pages/business/activity`).
- **Observed Attributes:** Profile settings, warranty durations, terms disclaimers, audit records.
- **Role Permissions:** Business Owner only.
- **Evidence Classification:** **Visually Observed** (Screenshots 6, 7, 8, 9, 10, 12, 20, 21).
