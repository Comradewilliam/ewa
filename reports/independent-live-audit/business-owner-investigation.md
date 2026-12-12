# Business Owner Investigation Report

**Role Verified:** `Business owner` in sidebar footer (`[REDACTED_NAME]`) and `"role": "business_owner"` in `GET /api/notifications/state` (`NETWORK CONFIRMED`).  
**Account State Observed:** Unfunded test business (`[REDACTED_BUSINESS]`, `0` Warrant/Invoice credits, `1.00` SMS credit, `0` WhatsApp credits, `0` stores configured, `1` historical warrant `#10860`, `1` customer, `1` product `Kisu`, `1` cashier).

---

## 1. Navigation & Shell Structure (`DIRECTLY OBSERVED`)
- **Sidebar (`aside.sidebar`, `260px`):** Collapsible via `#sidebarToggle` (`d-none d-lg-flex`) and `#sidebarToggleMobile` (`d-lg-none`). Houses 23 links across `OVERVIEW`, `OPERATIONS`, `BILLING`, and `SETTINGS`.
- **Topbar (`header.app-topbar`):** Contains only the mobile drawer toggle and `.app-topbar-spacer`—no store switcher or topbar notification bell was rendered.
- **Bottom Mobile Nav (`.bottom-nav`):** `Dashboard | Warrants | Invoices | Stock | Credits | Settings`.
- **Startup Modal (`#zeroCreditsModal`):** Displayed on Dashboard load (`Out of Credits`, `Close`, `Buy Credit` CTA). Dismissed read-only.

---

## 2. Module Findings (`DIRECTLY OBSERVED` / `NETWORK CONFIRMED`)

### Overview & Core Operations
- **Dashboard (`/pages/business/dashboard`):**
  - Header CTAs: `Buy Warrant Credits`, `Buy SMS Credits`, `New Warrant`.
  - Promo banner: `"STOCK DASHBOARD MODULE — Stock Dashboard ni bure — nunua credits mara moja tu"` (mentions `Tracking Returns`, `Pending Sales`, `Create Mkeka`, `Stock & Sales Tracking`) + WhatsApp zero-balance alert.
  - Date filter form (`Today`, `Yesterday`, `This Month`, `Last Month`, `This Year`, `Last Year`, `All Time`, `date_from`/`date_to` + `Apply`). Clicking `All Time` loaded historical stats (`1` warrant, `5 TZS`).
  - `Financial Summary` (`Recorded Sales`, `Issued Warrants`, `Average Sale`, `Credit Purchases`), `Quick Actions` (6 links), `Business Info` (`Warrant Products: 1`, `Cashiers: 1`, `Business Settings`).
- **Warrants (`/pages/business/warrants`, `view-warrant`, `create-warrant`, `edit-warrant`):**
  - List DataTable (`GET /api/warrants/list`): 13 columns (`Checkbox`, `#`, `CUSTOMER`, `PHONE`, `PRODUCT`, `USER NOTES`, `QTY`, `PRICE`, `ISSUED DATE`, `EXPIRES`, `STATUS`, `LINK OPENS`, `ACTIONS`), search/sort/columns/page-size (`20`), 5 KPIs (`Warrants`, `Created`, `Active`, `Recorded Sales`, `Public Link Opens`).
  - Row actions: `View`, `Edit`, `PDF` (`/api/warrants/export-pdf`), `PNG` (`/api/warrants/export-png`), `Add to Sales`, `Delete`.
  - `Import Warrants` modal inspected read-only: file upload (`CSV`/`TSV`/`TXT`/`JSON`/`XLSX`), `Headers in first row`, `Preview`, `Import Warrants`.
  - `View Warrant` (`#10860`): Displays QR PNG (`/api/warrants/qr`), inline base64 barcode, short link `https://ewarrant.co.tz/[REDACTED]`, `Download PDF`, `Download PNG`, `Copy Link`, `Resend SMS to customer`, `Resend WhatsApp`, and `Customer message resends` (`GET /api/warrants/resend-log`).
  - `Create Warrant`: Customer type (`Individual`/`Sales Agent`), phone/name autocomplete, region combobox, gender select, `note`, `record_as_sale` switch, repeatable products (`product_name`, `unit_price`, hidden `buying_price`, `serial_number` max 15 digits + `html5-qrcode` barcode scanner), `warranty_period` (`7 Days`..`12 months`) + `#expiry_preview`, `notification_mode`, `create_invoice_document` + type/mode, Quill `terms_html`.
  - `Edit Warrant`: Single-product edit form with scanner button; alerts if camera cannot start.
- **Stock Dashboard (`/pages/business/stock-dashboard`), Sales (`/pages/business/sales?quick_sale=1`), Stock Receipts (`/pages/business/stock-receipts`):**
  - All three returned **HTTP 402** (`Subscription Required - e-Warrant`) with `"Unlock Stock Dashboard for free"` and `Buy Credits` CTA. Unlocked stock workflows are `NOT VERIFIED` (`REQUIRES AUTHORIZATION`).
- **Invoices (`/pages/business/invoices`, `create-invoice`):**
  - 4 KPIs (`Documents`, `Billed`, `Balance Due`, `Receipts`), Type (`Invoices`, `Receipts`, `Proformas`) & Status (`Sent`, `Paid`, `Partial`, `Overdue`, `Cancelled`) filters, DataTable (`GET /api/invoices/list`, `0` rows).
  - `/pages/business/create-invoice`: Credit-gated when Warrant/Invoice and WhatsApp balances are both `0` (inputs disabled except issue/due dates; `Create & Send` disabled).
- **Customers (`/pages/business/customers`):**
  - Actions: `Export selected`, `Export all`, `Import`, `Add customer`. `1` row (`GET /api/customers/list`).
  - Inspected `Add customer` modal (`Full name *`, `Phone *`, `Email`, `Notes`) and Customer View modal (`GET /api/customers/get`, `GET /api/customers/warrants`).
- **Warrant Products (`/pages/business/products`):**
  - Hidden from sidebar by default; reachable from Dashboard `Business Info`. Lists `1` product (`Kisu`, `5 TZS`, `1` warrant) via `GET /api/products/list`.

### Communications, Staff, Billing & Settings
- **Google Contacts (`/pages/business/google-contacts`):** `Connect Google` (`/api/google/connect?mode=import`), status card (`GET /api/google/status`, `Not connected`), duplicate policy selector, import/remove/disconnect actions.
- **Reviews (`/pages/business/reviews`):** 4 KPIs + empty table (`GET /api/reviews/list`).
- **Cashiers (`/pages/business/cashiers`):** `1` row (`GET /api/cashiers/list`), **23 inline permission toggle switches** (`create_warrant` through `manage_business_profile`), `Add Cashier` modal inspected read-only (`Full Name *`, `Phone Number *`, `Password`, 23 checkboxes), `Login as cashier` impersonation & `Edit cashier` actions.
- **Bulk SMS (`/pages/business/sms`):** 3 KPIs (`1 SMS Credits`), 4 tabs (`Compose & Send` 3-step builder, `Campaigns`, `Message Logs`, `Buy SMS Credits` via Selcom at `30 TZS`/credit min `280` + `SMS Credit History`).
- **WhatsApp (`/pages/business/whatsapp`):** `0` credits, `Active` channel status, `en / ewarrantenglish`, `100 TZS`/credit (min `100`), `Customer Replies` DataTable (`GET /api/whatsapp/replies`).
- **Support (`/pages/business/support`):** Two-pane chat history (`5` messages, `GET /api/support/messages`) + composer.
- **Public Profile (`/pages/business/public-profile`):** **HTTP 402** (`Subscription required — Activate a package to use Public Profile`).
- **Credits (`/pages/business/credits`) & Credit Packages (`/pages/business/subscriptions`):**
  - Warrant/Invoice credits (`70 TZS`, min `100`), WhatsApp credits (`100 TZS`, min `100`), Selcom Mobile Money + Card/Bank/TanQR buttons, `Credit History` DataTable (`GET /api/credits/transactions`, `3` rows).
  - Packages: `1 Month` (`19,000 TZS`), `6 Months` (`90,000 TZS`), `12 Months` (`144,000 TZS`).
- **Reports (`/pages/business/reports`):** Date filters, `Export CSV` (disabled when 0 filtered rows), 6 KPIs, 16-column detail table (`GET /api/reports/custom`), and 7 analytics widgets (`GET /api/reports/business-analytics`).
- **Activity (`/pages/business/activity`):** `Special Notifications` / `Activity Logs` (`33` historical rows covering `login`, `logout`, `credit_purchase_initiated`, `permission_updated`, `sms_template_saved`, `support_message_sent`, `cashier_created`, `warrant_created`).
- **Stores (`/pages/business/stores`):** Empty (`0` stores, `GET /api/stores/list`); inspected `Add Store` (`#store_name`, `#store_phone`, `#store_address`, `#store_active`, `#store_use_in_warrant`, `#storeLogoFile`, `#store_sort`) and `Merge Stores` (`#merge_source_store`, `#merge_destination_store`, `#merge_confirmation`=`MERGE`) modals read-only.
- **Settings, Terms, Periods, Templates, Sender ID & SMS Logs:**
  - `Business Settings` (`/pages/business/profile`): Profile fields, `Business Logo` upload, cashier visibility flags (`show_buying_price_to_users`, `show_profit_to_users`, `sale_past_days_limit=3`), `warrant_products_menu_visible`, notification mode/recipients, `warrant_public_reviews_enabled`.
  - `Warrant Terms` (`/pages/business/terms`): Quill v1.3.7 Swahili default clauses.
  - `Warrant Periods` (`/pages/business/warrant-periods`): 6 active durations + preset (`1`–`36 months`) & custom (`1`–`3650 days`) builders.
  - `SMS Templates` (`/pages/business/sms-templates`): 4 templates with `{{variable}}` chips (`GET /api/sms/templates/list`).
  - `Sender ID` (`/pages/business/sender-id`): Locked banner (requires Warrant/SMS package) + 11-char form (`GET /api/sender-id/my-requests`).
  - `SMS Logs` (`/pages/business/sms-logs`): 2 sent warrant SMS rows (`GET /api/sms/logs`).
