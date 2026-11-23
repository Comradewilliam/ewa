# Screen Inventory & Mobile Adaptation Analysis

## 1. Document Scope

This document provides a systematic inventory of all screens, views, and modals identified in the eWarrant web platform. Each entry documents:
1. Production Route & Screen Title
2. Primary Observed Functionality
3. Observed Form Fields, Tables, and Modals
4. Mobile Adaptation Requirements for the Flutter Android application
5. Verification Source & Confidence Rating

---

## 2. Screen Classification Summary

The 35 captured desktop screenshots and extracted HTML templates represent **24 unique application views** grouped into 7 functional clusters:

| Cluster | Key Screens |
| :--- | :--- |
| **Authentication & Public** | Login, Registration, Forgot Password, Public Warranty Certificate Verification |
| **Executive & Overview** | Executive Dashboard, Date Filtering Modal, Store Selector, Zero-Credits Alert |
| **Warranty & Stock** | New Warrant Issue, Warrants Directory, Warrant Periods, Warrant Terms, Stock Dashboard |
| **Sales & Billing** | Invoices & Sales, Quick Sale Dialog, Warrant Credits Top-up, Credit Packages / Subscriptions |
| **CRM & Messaging** | Customer Directory, Google Contacts Import, Customer Reviews, Bulk SMS Composer, SMS Templates, Sender ID Request, SMS Logs, WhatsApp Cloud API Settings |
| **Staff & Multi-Branch** | Cashier Management, Stores / Branches Configuration |
| **Analytics & Settings** | Warrant Reports & Financial Summary, Activity Audit Log, Business Settings / Profile, Public Profile (Premium), Help & Support |

---

## 3. Comprehensive Screen-by-Screen Inventory

### Screen 01: Login (`/login`)
- **Observed Web Functionality:** Phone number and password authentication card. Toggle password visibility. Links to `/forgot-password` and `/register`. Submits JSON via POST to `/api/auth/login`. Displays error/success alert banners.
- **Form Controls:** 
  - `phone`: `<input type="tel">` with placeholder `0712345678`.
  - `password`: `<input type="password">` with toggle button.
  - `submit`: Primary button "Login".
- **Mobile Adaptation Requirements:**
  - Native Flutter phone number input with automatic formatting (`+255...` or `0...`).
  - Secure credential autofill support (Android Autofill Framework).
  - Biometric authentication trigger (Fingerprint / Face Unlock) for returning sessions.
  - No page reload; immediate transition to Dashboard via `GoRouter`.
- **Evidence Source:** `login.html`, `ewarrant.co.tz.har` (Class A). **Confidence: 100%**.

---

### Screen 02: Business Owner Registration (`/register`)
- **Observed Web Functionality:** Multi-field business onboarding form. Registration incentive: "Register & Get 50 Free Credits".
- **Form Controls:** Full Name, Phone Number, Business Name, Region (defaults to Dar es Salaam), Gender dropdown (`Male`, `Female`), Password (minlength 6).
- **Mobile Adaptation Requirements:**
  - Clean vertical mobile stepped form or single scrollable form with modern floating labels.
  - Searchable picker bottom sheet for Tanzania's 31 regions.
  - Clear promotional badge highlighting the 50 free trial credits.
  - Direct auto-login upon successful creation without manual re-authentication.
- **Evidence Source:** `register.php`, static HTML assets (Class B). **Confidence: 90%**.

---

### Screen 03: Public Warranty Verification (`/{hash_code}` or `/verify`)
- **Observed Web Functionality:** Unauthenticated digital certificate viewer accessed by scanning QR code or following public short link. Shows business branding, certificate number, product details, serial/IMEI, customer name/phone, issue date, warranty duration, expiry date, status badge (`Active`, `Expired`), and store terms.
- **Observed Elements:** QR code display box, verification badge, collapsible terms & conditions card, "Go Home" button if invalid.
- **Mobile Adaptation Requirements:**
  - Dedicated public verification mode accessible from the mobile app login screen without requiring authentication.
  - Native Camera QR / Barcode Scanner using `mobile_scanner` to scan certificates instantly.
  - Shareable digital warranty card (Native Android Share Sheet for WhatsApp / PDF export).
  - Offline cache of recently verified certificates.
- **Evidence Source:** `verify.php`, `ewarrant.co.tz3.har`, PDF sample (Class A & B). **Confidence: 100%**.

---

### Screen 04: Executive Dashboard (`/pages/business/dashboard`)
- **Observed Web Functionality:** Primary overview screen for Business Owners and Cashiers. Displays store selector chip, date range filter bar (`Today`, `Yesterday`, `This Month`, `Last Month`, `This Year`, `All Time`), metric cards, warranty dispatch charts, financial summary card, and out-of-credits modal.
- **Observed Components:**
  - Metric Card 1: Active Warrants count.
  - Metric Card 2: Recorded Sales today (TZS).
  - Metric Card 3: Issued Warrants count.
  - Metric Card 4: Remaining Warrant Credits badge.
  - Quick Action Buttons: `New Warrant`, `New Sale`.
  - Financial Summary Card: Revenue and sales volume breakdown.
  - Zero Credits Modal (`#zeroCreditsModal`): Alert prompting credit purchase.
- **Mobile Adaptation Requirements:**
  - Horizontal swipeable or 2x2 grid stat cards.
  - Date range filter converted into a compact horizontal pill carousel or bottom sheet filter.
  - Sticky Floating Action Button (FAB) for "New Warrant" and "Quick Sale".
  - Pull-to-refresh (`RefreshIndicator`) to sync fresh metrics without reloading.
- **Evidence Source:** `dashboard.html`, Screenshots 33, 34, 35, HAR 2 (Class A). **Confidence: 100%**.

---

### Screen 05: Issue New Warrant (`/pages/business/create-warrant`)
- **Observed Web Functionality:** Core transaction screen. Multi-section form:
  1. *Product Information:* Product name (with auto-complete search against existing catalog), Price in TZS, Quantity, Serial Number / IMEI with camera barcode/QR scanner integration (`html5-qrcode`).
  2. *Customer Details:* Full Name, Phone number, Customer Region.
  3. *Warranty Terms & Period:* Warranty duration selector (from pre-configured periods), Terms selector, Optional notes.
  - Header displays live credit balance (e.g. `23 Credits Remaining`).
- **Mobile Adaptation Requirements:**
  - Hardware camera scanner button that directly launches native Android camera with instant IMEI / Barcode detection.
  - Auto-suggest customer by typing phone number (queries `/api/customers/search`).
  - Auto-suggest product details by typing product name (queries `/api/products/search`).
  - Real-time credit deduction warning before final issuance confirmation.
  - Instant dispatch options: Send SMS, Send WhatsApp, Print Receipt, or View Certificate.
- **Evidence Source:** `create-warrant.php`, `app.js` product search, Screenshots 32 & 33 (Class A & B). **Confidence: 95%**.

---

### Screen 06: Warranty Certificates Directory (`/pages/business/warrants`)
- **Observed Web Functionality:** Full directory of issued warranty certificates. Data table with columns: Certificate No (`#10860`), Product Name, Price, Serial/IMEI, Customer Name & Phone, Issue Date, Expiry Date, Status Badge (`Active`, `Expired`, `Void`), and Actions (View Public QR, Download PDF, Resend SMS). Supports search, sorting, and pagination.
- **Mobile Adaptation Requirements:**
  - Replace desktop data table with responsive Flutter `ListView.separated` featuring rich Card tiles.
  - Card Tile Layout: Header with Certificate # & Status Badge; Body with Product Name, Serial/IMEI, and Customer Phone; Footer with Issue/Expiry dates and Quick Action buttons.
  - Search bar with debounce (400ms) and filter chips (`All`, `Active`, `Expiring Soon`, `Expired`).
  - Swipe-to-action or tap-for-bottom-sheet to view QR certificate or resend notification.
- **Evidence Source:** `warrants.php`, Screenshot 32, HAR 3 (Class A). **Confidence: 100%**.

---

### Screen 07: Stock & Inventory Dashboard (`/pages/business/stock-dashboard`)
- **Observed Web Functionality:** High-level inventory intelligence module. Displays total product SKUs, total inventory valuation (TZS), low stock alerts, out-of-stock items, fast-moving items, and store-specific stock allocations.
- **Observed Components:** Stock KPI cards, category breakdown, store filter selector, "Stock In" / "Stock Out" quick adjustment buttons.
- **Mobile Adaptation Requirements:**
  - Summary KPI cards at top.
  - Filterable product list showing current stock quantity with color-coded warning chips (Red: Out of Stock, Orange: Low Stock, Green: In Stock).
  - Quick barcode scan to lookup or adjust item inventory on the shelf.
- **Evidence Source:** `dashboard.html`, Screenshot 30, `app.js` (Class A). **Confidence: 90%**.

---

### Screen 08: Invoices & Sales (`/pages/business/invoices` & `/pages/business/sales`)
- **Observed Web Functionality:** Point-of-sale transaction records and invoice generation. Displays Invoice #, Customer, Date, Total Amount (TZS), Payment Status (`Paid`, `Pending`, `Partial`), Store Branch, and Action menu (Download PDF Invoice, Print Receipt).
- **Mobile Adaptation Requirements:**
  - Mobile receipt generator compatible with Bluetooth thermal printers (58mm / 80mm ESC/POS printers widely used in Tanzanian retail).
  - Filter by payment status and branch.
  - Quick sale modal allowing cashiers to record a cash, mobile money, or bank transfer sale rapidly.
- **Evidence Source:** `dashboard.html`, Screenshot 31, HAR 3 (Class A). **Confidence: 90%**.

---

### Screen 09: Customer Directory (`/pages/business/customers`)
- **Observed Web Functionality:** Merchant customer database. Table displaying Customer Name, Phone Number, Region, Total Warrants, Total Purchases, Last Activity Date, and Notes. Allows adding new customers and clicking to view customer history.
- **Mobile Adaptation Requirements:**
  - Mobile contact-book style interface with alphabetical index scroll or instant search.
  - One-tap phone call (`tel:`) and WhatsApp direct message (`https://wa.me/`) launch.
  - View individual customer purchase history and active warranties in a dedicated detail sheet.
- **Evidence Source:** Screenshot 28, Screenshot 29, `app.js` (Class A). **Confidence: 95%**.

---

### Screen 10: Google Contacts Import (`/pages/business/google-contacts`)
- **Observed Web Functionality:** OAuth2 integration allowing merchants to connect their Google Account to bulk-import contacts into their eWarrant customer database. Shows connected account status, sync history, and import mapping.
- **Mobile Adaptation Requirements:**
  - In native Android, rather than relying strictly on Google Web OAuth, integrate native `contacts_service` or Android `READ_CONTACTS` permission to allow importing contacts directly from the device's local phonebook.
  - Maintain support for cloud Google Contacts sync if backend requires it.
- **Evidence Source:** Screenshot 26, Screenshot 27, `import-wizard.js` (Class A & B). **Confidence: 85%**.

---

### Screen 11: Customer Reviews & Feedback (`/pages/business/reviews`)
- **Observed Web Functionality:** Displays customer feedback and star ratings submitted by customers after viewing their digital warranty certificate. Shows reviewer name, rating (1-5 stars), review text, product name, and date.
- **Mobile Adaptation Requirements:**
  - Card feed showing star ratings and customer sentiment.
  - Filter by rating (5 stars, 4 stars, etc.).
  - Notification badge for new incoming reviews.
- **Evidence Source:** Screenshot 25, `dashboard.html` (Class A). **Confidence: 90%**.

---

### Screen 12: Cashiers & Staff Management (`/pages/business/cashiers`)
- **Observed Web Functionality:** Business Owner screen for managing staff. Table of cashier accounts: Name, Phone Number, Assigned Store Branch(es), Status (`Active`, `Suspended`), Creation Date, and Action menu (Edit Permissions, Reset Password, Assign Stores).
- **Mobile Adaptation Requirements:**
  - List of cashiers with assigned branch badges.
  - Floating action button to "Add Cashier".
  - Simple modal to assign cashier to one or multiple stores.
  - Only visible and accessible to users with `role: "business_owner"`.
- **Evidence Source:** Screenshot 24, `dashboard.html`, `app.js` (Class A). **Confidence: 95%**.

---

### Screen 13: Stores & Branches (`/pages/business/stores`)
- **Observed Web Functionality:** Multi-branch setup. List of physical business locations: Store Name, Store Code / ID, Physical Address, Region, Contact Phone, and Assigned Cashiers count.
- **Mobile Adaptation Requirements:**
  - Branch cards with quick switch toggle.
  - Add / Edit store modal.
  - Only accessible to Business Owners.
- **Evidence Source:** Screenshot 11, `dashboard.html`, `app.js` (Class A). **Confidence: 95%**.

---

### Screen 14: Bulk SMS Composer (`/pages/business/sms`)
- **Observed Web Functionality:** Broadcast messaging tool. SMS campaign composer with recipient audience selector (`All Customers`, `Warranty Customers`, `Selected Store Buyers`, `Custom Numbers`), message textarea with character / page counter, dynamic template selector, and SMS credit balance check.
- **Mobile Adaptation Requirements:**
  - Compact mobile message composer with dynamic token chips (`{customer_name}`, `{product}`, etc.).
  - Estimated SMS credits deduction calculator shown before sending.
  - Confirmation alert before triggering live SMS dispatches.
- **Evidence Source:** Screenshot 23, `dashboard.html` (Class A). **Confidence: 90%**.

---

### Screen 15: SMS Templates (`/pages/business/sms-templates`)
- **Observed Web Functionality:** Pre-configured SMS notification templates (e.g., Warranty Created, Expiry Reminder, Promotion). List of templates with Edit modal to customize message wording and variables.
- **Mobile Adaptation Requirements:**
  - List of system templates with status toggles.
  - Template preview demonstrating how variables resolve for a sample customer.
- **Evidence Source:** Screenshots 3, 4, 5 (Class A). **Confidence: 95%**.

---

### Screen 16: Sender ID Request (`/pages/business/sender-id`)
- **Observed Web Functionality:** Form to request a custom 11-character alphanumeric SMS sender ID (e.g. `WILLY-ELECT`). Requires business verification questions (Registered business? Business stamp?). Shows notice if locked due to zero credit purchases.
- **Mobile Adaptation Requirements:**
  - Native form with character limit enforcer (max 11 chars, alphanumeric).
  - Status tracking timeline (Pending, Approved, Rejected) for submitted sender ID requests.
- **Evidence Source:** Screenshot 2, `dashboard.html` (Class A). **Confidence: 95%**.

---

### Screen 17: SMS Logs (`/pages/business/sms-logs`)
- **Observed Web Functionality:** Full audit trail of dispatched SMS messages. Table showing Message ID, Purpose (`Warrant`, `Broadcast`), Recipient Phone, Message text preview, Credits used, Delivery Status (`sent`, `failed`), Retry status, and Dispatch Timestamp.
- **Mobile Adaptation Requirements:**
  - Mobile log list with status badges (Green: Sent, Red: Failed).
  - Expandable card to read the complete dispatched message text.
  - Infinite scroll / pull-to-refresh backed by `/api/sms/logs`.
- **Evidence Source:** Screenshot 1, HAR 3 (Class A). **Confidence: 100%**.

---

### Screen 18: WhatsApp Cloud API (`/pages/business/whatsapp`)
- **Observed Web Functionality:** WhatsApp business notification configuration. Status of WhatsApp Cloud API connection, phone number verification, and automated dispatch toggles for digital warranty link delivery.
- **Mobile Adaptation Requirements:**
  - WhatsApp channel status card (Active / Inactive).
  - Toggle switches for automated warranty message delivery.
- **Evidence Source:** Screenshot 22, `dashboard.html` (Class A). **Confidence: 90%**.

---

### Screen 19: Warrant Credits Top-up (`/pages/business/credits`)
- **Observed Web Functionality:** Wallet and credits management. Displays current Warrant Credits balance, credit consumption history, and instant credit purchase options via local Tanzanian payment channels.
- **Mobile Adaptation Requirements:**
  - Prominent credit balance card at the top.
  - One-tap mobile money checkout (M-Pesa, Tigo Pesa, Airtel Money) with automated push prompt (STK Push / USSD push).
  - Credit ledger showing additions and deductions.
- **Evidence Source:** Screenshots 18, 19, `dashboard.html` (Class A). **Confidence: 95%**.

---

### Screen 20: Credit Packages & Subscriptions (`/pages/business/subscriptions`)
- **Observed Web Functionality:** Tiered subscription and bulk credit package catalog (Starter, Professional, Enterprise). Compares features, warranty quotas, SMS allotments, and prices in TZS.
- **Mobile Adaptation Requirements:**
  - Horizontal swipeable plan cards with feature comparison checks.
  - Direct integration into payment gateway bottom sheet.
- **Evidence Source:** Screenshots 16, 17, `dashboard.html` (Class A). **Confidence: 95%**.

---

### Screen 21: Financial & Warranty Reports (`/pages/business/reports`)
- **Observed Web Functionality:** Business intelligence reports. Includes:
  - Warranty issuance charts over time.
  - Recorded sales volume and revenue.
  - Credit purchase payment logs (`#ew-payment-history`).
  - Store-by-store performance comparisons.
- **Mobile Adaptation Requirements:**
  - Flutter charting (using `fl_chart`) for clean, interactive touch charts.
  - Quick export to PDF / CSV for sharing via email or messaging apps.
- **Evidence Source:** Screenshots 13, 14, 15, `dashboard.html` (Class A). **Confidence: 95%**.

---

### Screen 22: Activity Audit Log (`/pages/business/activity`)
- **Observed Web Functionality:** Chronological audit trail of user actions within the merchant account (warrants created, cashier logins, stock adjustments, profile changes).
- **Mobile Adaptation Requirements:**
  - Timeline view with user avatars, action tags, and timestamps.
- **Evidence Source:** Screenshot 12, `dashboard.html` (Class A). **Confidence: 90%**.

---

### Screen 23: Business Settings & Profile (`/pages/business/profile`)
- **Observed Web Functionality:** Merchant settings form: Business Name, Logo upload, Contact Phone, Region, TIN/Tax details, default warranty terms, physical store address.
- **Mobile Adaptation Requirements:**
  - Image picker (`image_picker`) for direct camera or gallery business logo upload.
  - Form validation with clear feedback.
- **Evidence Source:** Screenshots 9, 10, `dashboard.html` (Class A). **Confidence: 95%**.

---

### Screen 24: Warrant Terms & Periods (`/pages/business/terms` & `/pages/business/warrant-periods`)
- **Observed Web Functionality:** Configuration of standard legal terms and warranty durations (1 month, 3 months, 6 months, 1 year, etc.).
- **Mobile Adaptation Requirements:**
  - Manage durations and standard terms via simple modal bottom sheets.
- **Evidence Source:** Screenshots 6, 7, 8, `dashboard.html` (Class A). **Confidence: 95%**.
