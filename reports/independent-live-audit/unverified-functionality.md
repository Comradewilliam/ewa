# Unverified Functionality & Read-Only Boundaries

All workflows below could not be executed or observed end-to-end because of strict read-only audit constraints, `0` Warrant/WhatsApp credits, `0` stores, and `HTTP 402` paywalls on the test business account.

| Operation / Area | Reason Unverified | Classification |
|---|---|---|
| **Account Registration & Forgot Password** | Form submission causes account creation / SMS dispatch | `REQUIRES AUTHORIZATION` |
| **Issuing, Editing, Deleting, Importing Warrants & Resending SMS/WhatsApp** | Consumes Warrant/WhatsApp credits, mutates records, triggers SMS/WhatsApp | `REQUIRES AUTHORIZATION` |
| **Unlocked Stock Dashboard, Quick Sales, Stock Receipts, Mkeka, Returns, Purchases, Expenses, Transfers** | Returns `HTTP 402` (`Unlock Stock Dashboard for free`) on unfunded test account | `NOT VERIFIED` / `REQUIRES AUTHORIZATION` |
| **Unlocked Public Profile** | Returns `HTTP 402` (`Subscription required`) | `NOT VERIFIED` / `REQUIRES AUTHORIZATION` |
| **Creating Invoices, Receipts & Proformas** | Inputs disabled due to `0` Warrant/Invoice and `0` WhatsApp credits | `NOT VERIFIED` / `REQUIRES AUTHORIZATION` |
| **Adding/Editing/Importing Customers & Merging/Creating Stores** | Mutates CRM / store records (`0` stores configured; multi-store switcher unobserved) | `REQUIRES AUTHORIZATION` |
| **Multi-Store Cashier Branch Scoping & Switching** | Business has `0` stores and test Cashier has `store_ids: []` | `NOT VERIFIED` |
| **Cashier Permission Toggles, Add/Edit Cashier & Impersonation** | Mutates staff/session state | `REQUIRES AUTHORIZATION` |
| **Cashier `Create` / `Edit` / `Export` / `Purchase Credits` Permission Enforcement Beyond Current Set** | Only 1 Cashier exists with 7 of 23 permissions ON | `NOT VERIFIED` (for the 16 OFF / untested combinations) |
| **Sending Bulk SMS Campaigns, Saving Templates & Requesting Sender ID** | External SMS broadcast / Sender ID locked until package purchase | `REQUIRES AUTHORIZATION` |
| **Google Contacts OAuth & Contact Import** | Connects external Google account & imports contacts | `REQUIRES AUTHORIZATION` |
| **Sending Support Messages & Public Review Submission** | Mutates chat / review records (`warrant_public_reviews_enabled=0`) | `REQUIRES AUTHORIZATION` |
| **Selcom Mobile Money USSD / Card-Bank-TanQR Checkout & Package Activation** | Initiates financial charge | `REQUIRES AUTHORIZATION` |
| **PDF / PNG / CSV Binary Export Downloads** | Triggering file export mutations/downloads avoided or disabled (`0` rows) | `NOT VERIFIED` |
| **Editing Business Settings, Logo Upload, Terms & Periods** | Mutates merchant configuration | `REQUIRES AUTHORIZATION` |
