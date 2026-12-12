# Validation, Error Handling & Console Diagnostics

## 1. Observed HTTP Error & Gate Behaviors (`NETWORK CONFIRMED`)

| HTTP Status | Trigger Context | Observed UI / Body |
|:-:|:---|:---|
| **`402 Payment Required`** | Business Owner or Cashier visiting `/pages/business/stock-dashboard`, `/pages/business/sales?quick_sale=1`, `/pages/business/stock-receipts`; Business Owner visiting `/pages/business/public-profile`. | Renders branded lock/paywall screen (`Unlock Stock Dashboard for free` or `Subscription required`) with `Buy Credits` / `View Packages` CTA. Emits browser console `402` resource error. |
| **`403 Forbidden` (HTML)** | Cashier visiting `/pages/cashier/credits` (linked from `.bottom-nav`!) or blocked `/pages/business/*` routes. | Plain unstyled HTML: `Access Denied` — `You do not have the required permission.` or `You do not have permission to access this page.` + `Go to Dashboard` link. |
| **`403 Forbidden` (JSON)** | Cashier calling blocked `/api/*` endpoints. | Returns `{"success": false, ...}` with explicit messages (`"Permission denied: send_marketing_sms"`, `"Permission denied: purchase_credits"`, `"Permission denied: view_financial_reports"`, `"Permission denied: view_products"`, or `"Access denied"`). |
| **`302` Redirect (`edit_locked=1`)** | Cashier requesting `/pages/cashier/edit-warrant?uuid=...` or `/pages/business/edit-warrant?uuid=...` for a warrant older than 30 days. | Redirects to `/pages/cashier/view-warrant?uuid=...&edit_locked=1` and displays alert: `"Cashiers cannot edit warrants older than 30 days."` |

---

## 2. Observed Form Validation & Input Rules (`DIRECTLY OBSERVED` / `UI OBSERVED`)

| Screen / Form | Observed Constraints |
|---|---|
| **`/register`** | Required: `full_name`, `phone`, `business_name`, `business_region`, `business_gender`, `password`, `confirm_password`; optional `business_address`. |
| **`/login`** | Required: `phone` (`type="tel"`), `password` (`type="password"`). |
| **`Create Warrant`** | Required: `customer_type`, `customer_phone` (autocomplete >=3 digits), `customer_name` (autocomplete >=3 chars), `gender` (required for new customers), `product_name`, `serial_number` (digits only, max 15 digits), `warranty_period`. |
| **`Create Invoice`** | Credit-gated: all inputs except `issue_date` & `due_date` and `Create & Send` button are `disabled` when Warrant/Invoice and WhatsApp credits equal `0`. |
| **`Credits` & `Bulk SMS` Buy Cards** | Minimum purchase quantities: Warrant/Invoice `100` (`70 TZS`/ea), WhatsApp `100` (`100 TZS`/ea), Bulk SMS `280` (`30 TZS`/ea). |
| **`Sender ID`** | Locked until a Warrant or SMS package is purchased; `Preferred Sender Name *` max `11` chars (letters, numbers, spaces, hyphens). |
| **`Warrant Periods`** | Custom duration `Days` input `min=1`, `max=3650`; presets `1`–`36` months. |
| **`Merge Stores`** | Confirmation input requires typing exact word `MERGE`. |
| **`Business Settings`** | `sale_past_days_limit` numeric input (default `3`, `-1` disables limit). |

---

## 3. Browser Console & Accessibility Issues (`DIRECTLY OBSERVED`)
- **Missing `<label for>` associations:** Flagged across `/login` (2), `/forgot-password` (1), `/register` (8), `Create Warrant` (13), `Edit Warrant` (10), and `Dashboard` (1–2).
- **Missing `id`/`name` or `autocomplete` attributes:** Flagged on `/register` (caused Chrome password autofill to insert a phone number into `Region *`) and `Create Warrant` (4).
- **Camera fallback alert on `Edit Warrant`:** Displays `"Camera could not start or the scanner script failed to load. Enter the barcode manually."` when no camera is accessible.
- **PWA info log:** `Banner not shown: beforeinstallpromptevent.preventDefault() called.` on every page.
