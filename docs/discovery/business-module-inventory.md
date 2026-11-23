# Business Module Inventory — eWarrant Platform

## 1. Executive Summary

Based on authentic production captures, extracted application assets, and network traffic analysis, this document details the **14 core business modules** comprising the eWarrant platform.

Each module is defined by its:
- Business Objective
- Verified Functionality & Workflows
- Observed Data Entities & Attributes
- User Roles & Access Rules
- Integration Dependencies
- Open Production Inquiries

---

## 2. Business Modules Matrix

```mermaid
flowchart TD
    subgraph Core["Core Operations"]
        M1[M01: Authentication & Session]
        M2[M02: Dashboard & Intelligence]
        M3[M03: Warranty Lifecycle]
        M4[M04: Public QR Verification]
    end

    subgraph Commerce["Inventory & Commerce"]
        M5[M05: Stock & Inventory]
        M6[M06: Sales & Invoicing]
        M7[M07: Customer Relationship]
    end

    subgraph Operations["Multi-Store & Staff"]
        M8[M08: Multi-Store & Branches]
        M9[M09: Cashiers & Staff]
    end

    subgraph Messaging["Communications"]
        M10[M10: Bulk SMS Engine]
        M11[M11: WhatsApp Cloud API]
    end

    subgraph Billing["Finances & Governance"]
        M12[M12: Credits & Subscriptions]
        M13[M13: Reports & Financials]
        M14[M14: Settings & Terms]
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

## 3. Module Specifications

### Module 01: Authentication & Identity Management
- **Description:** Entry point for Business Owners and Cashiers. Authenticates users using Tanzanian phone numbers and passwords.
- **Verified Workflows:**
  - Phone + Password login (`/api/auth/login`).
  - Business Owner registration with onboarding promo of 50 credits (`/api/auth/register`).
  - Forgot password request via SMS OTP or reset link (`/forgot-password`).
  - Session termination (`/api/auth/logout`).
- **Verified Entities:** User ID, Phone, Password Hash, Role (`business_owner` | `cashier`), Business ID, Store Scope, Active Token/Cookie.
- **Role Permissions:** Public (unauthenticated), Business Owner, Cashier.
- **Mobile Considerations:** Must implement token-based authentication (Bearer JWT) with refresh capability and biometric device lock.

---

### Module 02: Dashboard & Executive Intelligence
- **Description:** Real-time operational cockpit summarizing business performance across branches.
- **Verified Workflows:**
  - Date range filtering (`Today`, `Yesterday`, `This Month`, `Last Month`, `This Year`, `All Time`, Custom).
  - Store branch scoping (`All Stores` or specific Store ID via `/api/context/active-store`).
  - Live metric visualization: Active Warrants, Recorded Sales, Issued Warrants, Credits Balance.
  - Financial summary breakdown.
  - Zero-credit alert modal triggers when balance reaches 0.
- **Observed Data Points:** Active warrant count, today's revenue (TZS), credit balance, recent dispatches.
- **Role Permissions:** Business Owners see aggregate or branch data; Cashiers see data scoped strictly to their assigned branch.

---

### Module 03: Warranty Lifecycle Management
- **Description:** Core value proposition of eWarrant. Digital warranty issuance, serial number tracking, certificate generation, and lifecycle monitoring.
- **Verified Workflows:**
  - Single-page warrant creation form (`/pages/business/create-warrant`).
  - Product catalog autocomplete and price lookup (`/api/products/search`).
  - Customer phone number autocomplete and auto-association (`/api/customers/search`).
  - Barcode and IMEI optical scanning via device camera.
  - Credit deduction per issued warrant certificate.
  - Automated SMS and WhatsApp dispatch containing digital certificate link.
  - PDF warranty certificate generation.
  - Warranty list browsing, search, and status tracking (`Active`, `Expired`, `Void`).
- **Observed Data Points:** Certificate No, Hash Code (clean URL slug), Product Name, Price (TZS), Quantity, Serial Number / IMEI, Customer Name, Customer Phone, Customer Region, Issue Date, Expiry Date, Warranty Period ID, Terms ID, Store ID, Cashier/User ID.
- **Role Permissions:** Both Business Owners and Cashiers can issue and view warrants.

---

### Module 04: Public QR Warranty Verification
- **Description:** Consumer-facing warranty validation interface accessible without logging in. Protects consumers against counterfeit goods and unauthorized claims.
- **Verified Workflows:**
  - Clean URL lookup (`https://ewarrant.co.tz/{hash_code}`).
  - QR Code optical scanning from physical receipts, products, or packaging.
  - Renders digital warranty certificate with business branding, product photo/specs, IMEI number, issue/expiry dates, validity status, and store warranty policies.
  - Customer review submission directly from the certificate page.
- **Observed Data Points:** Hash Code, Business Name, Business Phone, Product Name, Serial/IMEI, Customer Name, Issue Date, Expiry Date, Status (`Active`, `Expired`), Warranty Terms text.
- **Role Permissions:** Public access (no login required).

---

### Module 05: Stock & Inventory Management
- **Description:** Product tracking, inventory counts, and stock movement across store locations.
- **Verified Workflows:**
  - Stock Dashboard (`/pages/business/stock-dashboard`).
  - Product catalog listing with stock levels per branch.
  - Low stock warning badges.
  - Barcode lookup for inventory counting.
  - Stock adjustments (Stock In / Stock Out).
- **Observed Data Points:** Product ID, SKU/Barcode, Product Name, Category, Purchase Price, Selling Price, Current Stock Qty, Min Stock Alert Level, Store ID.
- **Role Permissions:** Business Owner has full read/write; Cashier has read/adjust permissions scoped to assigned store.

---

### Module 06: Sales & Invoicing
- **Description:** Point-of-sale transaction recording and receipt issuance linked with warranty creation.
- **Verified Workflows:**
  - Quick sale recording modal (`/pages/business/sales?quick_sale=1`).
  - Invoice generation (`/pages/business/invoices`).
  - Payment status tracking (`Paid`, `Pending`, `Partial`).
  - Thermal receipt printing and PDF invoice download.
- **Observed Data Points:** Invoice ID, Customer ID, Store ID, Items List (Product, Qty, Unit Price, Subtotal), Total Amount, Payment Method (Cash, Mobile Money, Bank), Payment Status, Date.
- **Role Permissions:** Both Business Owners and Cashiers can record sales.

---

### Module 07: Customer Relationship Management (CRM)
- **Description:** Merchant customer directory automatically updated with every warranty issued or sale made.
- **Verified Workflows:**
  - Customer directory browsing and search (`/pages/business/customers`).
  - Automatic customer profile creation or update on warrant issuance by phone number.
  - Customer purchase history and active warranty certificates.
  - Google Contacts bulk import via OAuth / contacts file (`/pages/business/google-contacts`).
- **Observed Data Points:** Customer ID, Full Name, Phone Number, Region, Notes, Total Warrants, Total Spent (TZS), Created Timestamp.
- **Role Permissions:** Business Owners have full view; Cashiers see customers associated with their store transactions.

---

### Module 08: Multi-Store & Branch Operations
- **Description:** Multi-location business management allowing retail chains to manage multiple branches under one merchant umbrella.
- **Verified Workflows:**
  - Store listing and branch registration (`/pages/business/stores`).
  - Global store switcher dropdown affecting all dashboard queries and table filters (`/api/context/active-store`).
  - Independent stock and cashier allocations per branch.
- **Observed Data Points:** Store ID, Business ID, Store Name, Location/Address, Region, Contact Phone, Status.
- **Role Permissions:** Business Owner only.

---

### Module 09: Cashier & Staff Management
- **Description:** Staff authorization and delegation system for counter employees.
- **Verified Workflows:**
  - Cashier account creation (`/pages/business/cashiers`).
  - Store branch assignment (single store or multiple stores).
  - Granular permission flags (e.g. Can issue warrants, Can view stock, Can record sales).
  - Cashier password reset and status toggles (`Active`, `Suspended`).
- **Observed Data Points:** Cashier ID, Name, Phone Number, Assigned Stores List, Status, Created Date.
- **Role Permissions:** Business Owner only.

---

### Module 10: Bulk SMS Communications
- **Description:** Integrated SMS messaging system for warranty notifications, promotional broadcasts, and customer engagement.
- **Verified Workflows:**
  - Campaign composer with recipient segment targeting (`/pages/business/sms`).
  - SMS template management with dynamic variables (`/pages/business/sms-templates`).
  - Custom 11-character Sender ID application (`/pages/business/sender-id`).
  - Live SMS dispatch audit logs with delivery status (`/pages/business/sms-logs`).
  - SMS credit purchase and balance monitoring.
- **Observed Data Points:** SMS Log ID, Business ID, Store ID, Phone Number, Message Body, Purpose (`Warrant`, `Broadcast`), Credits Cost, Delivery Status (`sent`, `failed`), Timestamp.
- **Role Permissions:** Business Owner only (Cashiers trigger automated warranty SMS only).

---

### Module 11: WhatsApp Cloud API Integration
- **Description:** Direct WhatsApp notifications delivering digital warranty links and customer alerts.
- **Verified Workflows:**
  - Meta WhatsApp Cloud API connection status (`/pages/business/whatsapp`).
  - Automated post-warranty dispatch trigger via WhatsApp template.
  - Delivery receipt monitoring.
- **Observed Data Points:** WhatsApp Account ID, Phone Number ID, Template Name, Delivery Status.
- **Role Permissions:** Business Owner only.

---

### Module 12: Credits, Billing & Subscriptions
- **Description:** Monetization and usage quota engine. Merchants purchase Warrant Credits and SMS Credits to issue certificates and send notifications.
- **Verified Workflows:**
  - Credit balance display across all pages.
  - Buy Warrant Credits top-up (`/pages/business/credits`).
  - Subscription / Credit Packages tier comparison (`/pages/business/subscriptions`).
  - Mobile Money payment processing (M-Pesa, Tigo Pesa, Airtel Money, Halopesa).
  - Out of credits blocking modal (`#zeroCreditsModal`).
  - Payment history ledger (`#ew-payment-history`).
- **Observed Data Points:** Credit Balance, Package ID, Package Name, Price (TZS), Payment Reference, Payment Method, Status, Timestamp.
- **Role Permissions:** Business Owner only.

---

### Module 13: Financials, Analytics & Reporting
- **Description:** Historical business reporting and financial exports.
- **Verified Workflows:**
  - Warrant issuance trends and expiration projections (`/pages/business/reports`).
  - Revenue, average transaction value, and store performance comparisons.
  - Credit consumption ledger.
  - CSV / PDF export capabilities.
- **Observed Data Points:** Aggregated totals, date buckets, branch groupings, payment transactions.
- **Role Permissions:** Business Owner only.

---

### Module 14: Settings, Terms & Governance
- **Description:** Business profile configuration, legal disclaimers, and warranty duration definitions.
- **Verified Workflows:**
  - Business profile, logo, TIN, and address updates (`/pages/business/profile`).
  - Custom Warranty Periods configuration (`1 Month`, `6 Months`, `1 Year`, etc.) (`/pages/business/warrant-periods`).
  - Warranty Terms & Legal Disclaimers editor (`/pages/business/terms`).
  - Public Profile page customization (`/pages/business/public-profile`).
  - Support ticketing and WhatsApp help desk (`/pages/business/support`).
  - Activity audit log review (`/pages/business/activity`).
- **Observed Data Points:** Profile settings, Duration entries, Terms entries, Audit log records.
- **Role Permissions:** Business Owner only.
