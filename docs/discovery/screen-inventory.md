# Screen Inventory & Mobile Adaptation Analysis

## 1. Document Scope

This document provides a systematic inventory of all screens, views, and modals identified in the eWarrant web platform. Each entry documents:
1. Production Route & Screen Title
2. Primary Observed Functionality
3. Observed Form Fields, Tables, and Modals
4. Mobile Adaptation Considerations for the Flutter Android application
5. Evidence Classification using the 6 standardized project classes

---

## 2. Screen Classification Summary

The 35 captured desktop screenshots and extracted HTML templates represent **24 unique application views** grouped into 7 functional clusters:

| Cluster | Key Screens | Primary Evidence Classification |
| :--- | :--- | :--- |
| **Authentication & Public** | Login, Registration, Forgot Password, Public Warranty Certificate Verification | Visually Observed / Extracted Frontend Reference |
| **Executive & Overview** | Executive Dashboard, Date Filtering Modal, Store Selector, Zero-Credits Alert | Visually Observed / HAR Confirmed |
| **Warranty & Stock** | New Warrant Issue, Warrants Directory, Warrant Periods, Warrant Terms, Stock Dashboard | Visually Observed |
| **Sales & Billing** | Invoices & Sales, Quick Sale Dialog, Warrant Credits Top-up, Credit Packages / Subscriptions | Visually Observed |
| **CRM & Messaging** | Customer Directory, Google Contacts Import, Customer Reviews, Bulk SMS Composer, SMS Templates, Sender ID Request, SMS Logs, WhatsApp Cloud API Settings | Visually Observed / HAR Confirmed |
| **Staff & Multi-Branch** | Cashiers Management, Stores / Branches Configuration | Visually Observed |
| **Analytics & Settings** | Warrant Reports & Financial Summary, Activity Audit Log, Business Settings / Profile, Public Profile (Premium), Help & Support | Visually Observed |

---

## 3. Comprehensive Screen-by-Screen Inventory

### Screen 01: Login (`/login`)
- **Observed Web Functionality:** Phone number and password authentication card. Toggle password visibility. Links to `/forgot-password` and `/register`. Submits via AJAX. Displays error/success alert banners.
- **Form Controls:** 
  - `phone`: `<input type="tel">` with placeholder `[PHONE_NUMBER]`.
  - `password`: `<input type="password">` with toggle button.
  - `submit`: Primary button "Login".
- **Mobile Adaptation Considerations:**
  - Standard Flutter phone number input and password field with visibility toggle.
  - Clear loading spinner and error message banner during submission.
  - Transition to Dashboard via `GoRouter` upon verified authentication.
  - **Unknown / Requires Verification:** The production mobile authentication contract (whether JWT, session token, or API key) must be confirmed by the client engineering team.
- **Evidence Classification:** **Visually Observed** (Screenshot) & **Extracted Frontend Reference** (`login.html`, `app.js`).

---

### Screen 02: Business Owner Registration (`/register`)
- **Observed Web Functionality:** Business onboarding form for Business Owners.
- **Form Controls:** Full Name, Phone Number, Business Name, Region (defaults to Dar es Salaam), Gender dropdown (`Male`, `Female`), Password (minlength 6).
- **Mobile Adaptation Considerations:**
  - Vertical scrollable form with validation error handling.
  - Region selection picker supporting Tanzania's 31 regions.
  - Auto-login or direct transition to login upon successful creation.
  - **Note on Promotional Credits:** The prototype text mentioning "50 Free Credits" is an unverified template label; actual promotional credit allotment requires backend confirmation.
- **Evidence Classification:** **Visually Observed** (Screenshot) & **Extracted Frontend Reference** (`register.php`).

---

### Screen 03: Public Warranty Verification (`/{hash_code}` or `/verify`)
- **Observed Web Functionality:** Public, unauthenticated digital certificate viewer accessed by scanning a QR code or navigating to a verification link. Displays merchant branding, certificate number, product details, serial/IMEI, customer name/phone, issue date, warranty duration, expiry date, status badge (`Active`, `Expired`), and store terms.
- **Observed Elements:** QR code display box, verification badge, collapsible terms card, "Go Home" button if invalid.
- **Mobile Adaptation Considerations:**
  - Dedicated public verification feature accessible directly from the mobile app login screen without requiring user login.
  - In-app camera scanner using `mobile_scanner` to scan physical QR codes.
  - Manual text input fallback to look up by warranty certificate number or serial/IMEI.
  - Requires active internet connection to query verification state from backend.
- **Evidence Classification:** **Visually Observed** (Screenshot) & **HAR Confirmed** (HAR 3 short link verification).

---

### Screen 04: Executive Dashboard (`/pages/business/dashboard`)
- **Observed Web Functionality:** Primary overview screen for Business Owners and Cashiers. Displays store selector chip, date range filter bar (`Today`, `Yesterday`, `This Month`, `Last Month`, `This Year`, `All Time`), metric cards, warranty dispatch volume, financial summary, and out-of-credits alert dialog.
- **Observed Components:**
  - Metric Card 1: Active Warrants count.
  - Metric Card 2: Recorded Sales today (TZS).
  - Metric Card 3: Issued Warrants count.
  - Metric Card 4: Remaining Warrant Credits badge.
  - Quick Action Buttons: `New Warrant`, `New Sale`.
  - Financial Summary Card: Revenue and volume totals.
  - Zero Credits Modal (`#zeroCreditsModal`): Alert prompting credit purchase.
- **Mobile Adaptation Considerations:**
  - Responsive metric cards with clean loading skeletons.
  - Date range selector implemented as a compact carousel or bottom sheet.
  - Pull-to-refresh to fetch updated metrics over internet.
  - Prominent action buttons for New Warrant and Quick Sale.
- **Evidence Classification:** **Visually Observed** (Screenshots 33, 34, 35) & **HAR Confirmed** (HAR 2 dashboard load).

---

### Screen 05: Issue New Warrant (`/pages/business/create-warrant`)
- **Observed Web Functionality:** Core transaction view. Multi-section form:
  1. *Product Information:* Product name, Price in TZS, Quantity, Serial Number / IMEI with camera barcode/QR scanner integration.
  2. *Customer Details:* Full Name, Phone number, Customer Region.
  3. *Warranty Terms & Period:* Warranty duration selector, Terms selector, Optional notes.
  - Header displays current credit balance.
- **Mobile Adaptation Considerations:**
  - Camera scanner button to read barcode/QR from hardware camera.
  - Real-time network queries for product and customer autocomplete.
  - Protection against duplicate submission (disable button and show progress indicator on submit).
  - Clear error dialog if warrant credits are depleted.
- **Evidence Classification:** **Visually Observed** (Screenshots 32, 33) & **Extracted Frontend Reference** (`create-warrant.php`, `app.js`).

---

### Screen 06: Warranty Certificates Directory (`/pages/business/warrants`)
- **Observed Web Functionality:** Full directory of issued warranty certificates. Data table with columns: Certificate No, Product Name, Price, Serial/IMEI, Customer Name & Phone, Issue Date, Expiry Date, Status Badge (`Active`, `Expired`, `Void`), and Action menu (View Public QR, Download PDF).
- **Mobile Adaptation Considerations:**
  - Transform desktop table into a card-based `ListView`.
  - Filter chips for status (`All`, `Active`, `Expired`).
  - Search bar with debounced network query.
  - Tapping a card opens certificate details with option to view or share public link.
- **Evidence Classification:** **Visually Observed** (Screenshot 32) & **Extracted Frontend Reference** (`warrants.php`).

---

### Screen 07: Stock & Inventory Dashboard (`/pages/business/stock-dashboard`)
- **Observed Web Functionality:** Inventory intelligence view. Displays product catalog, total inventory valuation (TZS), low stock warnings, out-of-stock items, and store-specific stock allocation.
- **Observed Components:** Stock KPI cards, category filter, store branch selector, "Stock In" / "Stock Out" buttons.
- **Mobile Adaptation Considerations:**
  - Summary KPI cards at top of screen.
  - Filterable product list with color-coded inventory status badges.
  - Barcode search to quickly locate items in stock.
  - **Unknown / Requires Verification:** Stock adjustment API endpoints and cashier permissions require backend confirmation.
- **Evidence Classification:** **Visually Observed** (Screenshot 30) & **Extracted Frontend Reference** (`dashboard.html`).

---

### Screen 08: Invoices & Sales (`/pages/business/invoices` & `/pages/business/sales`)
- **Observed Web Functionality:** Point-of-sale transaction records and invoice generation. Displays Invoice ID, Customer, Date, Total Amount (TZS), Payment Status (`Paid`, `Pending`, `Partial`), Store Branch, and Action menu (View Invoice, Download PDF).
- **Mobile Adaptation Considerations:**
  - Mobile transaction cards with clear payment status badges.
  - Quick sale entry modal allowing cashiers to record cash, mobile money, or bank transfer sales.
  - Digital receipt sharing via Android system share sheet.
  - *Optional Future Consideration:* Bluetooth thermal printing can be evaluated as a post-MVP enhancement if requested by the client.
- **Evidence Classification:** **Visually Observed** (Screenshot 31) & **Extracted Frontend Reference** (`dashboard.html`).

---

### Screen 09: Customer Directory (`/pages/business/customers`)
- **Observed Web Functionality:** Merchant customer database. Table displaying Customer Name, Phone Number, Region, Total Warrants, Total Purchases, Last Activity Date, and Notes.
- **Mobile Adaptation Considerations:**
  - Searchable contact list with phone number display.
  - Tap-to-call (`tel:`) and tap-to-WhatsApp intent triggers.
  - Detail screen showing historical warranties issued to the selected customer.
- **Evidence Classification:** **Visually Observed** (Screenshots 28, 29).

---

### Screen 10: Google Contacts Import (`/pages/business/google-contacts`)
- **Observed Web Functionality:** Cloud integration card allowing merchants to connect their Google Account to import contacts into their customer directory. Shows sync status and column mapping.
- **Mobile Adaptation Considerations:**
  - View Google Contacts sync status.
  - *Optional Future Consideration:* Native Android address book import (`READ_CONTACTS`) is noted as an alternative proposal for client review.
- **Evidence Classification:** **Visually Observed** (Screenshots 26, 27) & **Extracted Frontend Reference** (`import-wizard.js`).

---

### Screen 11: Customer Reviews & Feedback (`/pages/business/reviews`)
- **Observed Web Functionality:** Displays customer feedback and 1-5 star ratings submitted via the public warranty verification certificate.
- **Mobile Adaptation Considerations:**
  - Card feed showing star ratings, review comments, and associated product names.
  - Empty state when no reviews have been submitted.
- **Evidence Classification:** **Visually Observed** (Screenshot 25).

---

### Screen 12: Cashiers & Staff Management (`/pages/business/cashiers`)
- **Observed Web Functionality:** Business Owner screen for managing counter employees. Table of cashier accounts: Name, Phone Number, Assigned Store Branch(es), Status (`Active`, `Suspended`), and Actions (Edit Permissions, Reset Password).
- **Mobile Adaptation Considerations:**
  - Cashier list with store assignment chips.
  - Form to add new cashier or edit branch assignments.
  - Restricted to users with Business Owner role.
  - **Unknown / Requires Verification:** Cashier permission granularity must be verified through backend documentation.
- **Evidence Classification:** **Visually Observed** (Screenshot 24) & **Client Confirmed** (Cashiers are optional staff role).

---

### Screen 13: Stores & Branches (`/pages/business/stores`)
- **Observed Web Functionality:** Multi-branch setup. List of physical business locations: Store Name, Store Code, Physical Address, Region, Contact Phone, and Assigned Cashiers count.
- **Mobile Adaptation Considerations:**
  - Store cards with branch details.
  - Form to add or edit store locations.
  - Restricted to Business Owners.
- **Evidence Classification:** **Visually Observed** (Screenshot 11).

---

### Screen 14: Bulk SMS Composer (`/pages/business/sms`)
- **Observed Web Functionality:** SMS broadcast composer with audience targeting (`All Customers`, `Warranty Customers`, `Selected Store Buyers`, `Custom Numbers`), message textarea with character counter, template selector, and credit balance indicator.
- **Mobile Adaptation Considerations:**
  - Composer screen with dynamic placeholder tag chips (`{customer_name}`, etc.).
  - Estimated credit cost calculation prior to dispatch.
  - Confirmation alert before submitting broadcast to avoid accidental credit loss.
- **Evidence Classification:** **Visually Observed** (Screenshot 23).

---

### Screen 15: SMS Templates (`/pages/business/sms-templates`)
- **Observed Web Functionality:** Pre-configured SMS notification templates (e.g., Warranty Created, Expiry Reminder). List of templates with edit modal for message text and variables.
- **Mobile Adaptation Considerations:**
  - Template list with preview and edit capabilities.
- **Evidence Classification:** **Visually Observed** (Screenshots 3, 4, 5).

---

### Screen 16: Sender ID Request (`/pages/business/sender-id`)
- **Observed Web Functionality:** Form to request a custom 11-character alphanumeric SMS sender ID. Requires business verification answers (Registered business? Business stamp?). Shows locked notice if credit purchase requirement is unmet.
- **Mobile Adaptation Considerations:**
  - Form with 11-character alphanumeric input validation.
  - Request status tracking indicator.
- **Evidence Classification:** **Visually Observed** (Screenshot 2).

---

### Screen 17: SMS Logs (`/pages/business/sms-logs`)
- **Observed Web Functionality:** Audit log of dispatched SMS messages. Table showing Message ID, Purpose (`Warrant`, `Broadcast`), Recipient Phone, Message text preview, Credits used, Delivery Status (`sent`, `failed`), and Timestamp.
- **Mobile Adaptation Considerations:**
  - Chronological message log with status badges (Green: Sent, Red: Failed).
  - Expandable cards to view full dispatched text.
  - Backed by confirmed endpoint `GET /api/sms/logs`.
- **Evidence Classification:** **Visually Observed** (Screenshot 1) & **HAR Confirmed** (HAR 3 endpoint).

---

### Screen 18: WhatsApp Cloud API (`/pages/business/whatsapp`)
- **Observed Web Functionality:** WhatsApp business notification configuration. Status of WhatsApp Cloud API connection and automated dispatch toggles.
- **Mobile Adaptation Considerations:**
  - Status indicator card for WhatsApp connectivity.
  - Automated dispatch notification toggles.
  - **Unknown / Requires Verification:** API contract for managing WhatsApp templates requires backend documentation.
- **Evidence Classification:** **Visually Observed** (Screenshot 22).

---

### Screen 19: Warrant Credits Top-up (`/pages/business/credits`)
- **Observed Web Functionality:** Wallet and credits management. Displays current Warrant Credits balance, credit consumption ledger, and credit purchase options.
- **Mobile Adaptation Considerations:**
  - Prominent credit balance header card.
  - Payment initiation interface for purchasing credits in TZS.
  - Transaction history ledger.
  - **Unknown / Requires Verification:** In-app mobile payment integration contract (STK Push vs Webview) requires client confirmation.
- **Evidence Classification:** **Visually Observed** (Screenshots 18, 19).

---

### Screen 20: Credit Packages & Subscriptions (`/pages/business/subscriptions`)
- **Observed Web Functionality:** Tiered subscription and bulk credit package catalog. Compares features, warranty quotas, SMS allotments, and prices in TZS.
- **Mobile Adaptation Considerations:**
  - Plan comparison cards with feature lists and pricing in TZS.
  - Select package button linking to payment workflow.
- **Evidence Classification:** **Visually Observed** (Screenshots 16, 17).

---

### Screen 21: Financial & Warranty Reports (`/pages/business/reports`)
- **Observed Web Functionality:** Analytics dashboard. Includes warranty issuance charts over time, recorded sales totals, payment history (`#ew-payment-history`), and store comparisons.
- **Mobile Adaptation Considerations:**
  - Clean touch-interactive charts (using `fl_chart`).
  - Date range filtering and store branch scoping.
  - Restricted to Business Owners.
- **Evidence Classification:** **Visually Observed** (Screenshots 13, 14, 15).

---

### Screen 22: Activity Audit Log (`/pages/business/activity`)
- **Observed Web Functionality:** Chronological audit trail of user actions within the merchant account (warrants created, logins, stock updates).
- **Mobile Adaptation Considerations:**
  - Feed view with action tags and timestamps.
- **Evidence Classification:** **Visually Observed** (Screenshot 12).

---

### Screen 23: Business Settings & Profile (`/pages/business/profile`)
- **Observed Web Functionality:** Merchant configuration form: Business Name, Logo upload, Contact Phone, Region, TIN/Tax details, default warranty terms, physical store address.
- **Mobile Adaptation Considerations:**
  - Form for updating business details.
  - Image picker for logo upload.
  - Restricted to Business Owners.
- **Evidence Classification:** **Visually Observed** (Screenshots 9, 10).

---

### Screen 24: Warrant Terms & Periods (`/pages/business/terms` & `/pages/business/warrant-periods`)
- **Observed Web Functionality:** Management of standard warranty durations and legal disclaimers attached to certificates.
- **Mobile Adaptation Considerations:**
  - List of configured durations with add/edit dialogs.
  - Legal terms editor.
- **Evidence Classification:** **Visually Observed** (Screenshots 6, 7, 8).
