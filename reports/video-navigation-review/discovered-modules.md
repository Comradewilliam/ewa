# Discovered Modules & Workflows

- **Source Video:** `Recording 2026-11-25 014140.mp4` (`00:08:19`)
- **Classification Legend (per TASK 002A):**
  - **VIDEO DIRECTLY OBSERVED:** Module/screen, URL, text, or UI interaction clearly shown in extracted video frames.
  - **VIDEO INFERRED:** Workflow dependency or functional relationship directly implied by copy, labels, or activity logs visible in the video, though not executed end-to-end.
  - **NOT VISIBLE:** Module, role, state, or sub-flow not rendered in the video.
  - **REQUIRES LIVE WEBSITE VERIFICATION:** Behavior that requires authorized live interaction or backend documentation (API contracts, permissions enforcement, unlocked modules, validation regexes).

---

## 1. Module Inventory & Classification

| # | Module / Screen | Route Shown | Entry Point | Classification | Key Observations & Boundaries |
|---|---|---|---|---|---|
| 1 | Public Landing Page | `/` (`ewarrant.co.tz`) | Direct URL (`08:04`) | `VIDEO DIRECTLY OBSERVED` | Marketing sections (`Capabilities`, `Operations Suite`), social proof (`352+`), `Login` & `Register` triggers, `Install App` CTA. Public warranty lookup route was not navigated to directly. |
| 2 | Authentication (`/login`) | `/login` | Initial screen (`00:00`) & post-logout (`07:56`) | `VIDEO DIRECTLY OBSERVED` | Phone + Password login with show/hide toggle and inline `Login successful` state. `Forgot password?` and `Register as Business Owner` flows are `NOT VISIBLE`. |
| 3 | Business Dashboard | `/pages/business/dashboard` | Post-login redirect & Sidebar `Overview -> Dashboard` | `VIDEO DIRECTLY OBSERVED` | Date-filtered KPIs (`Today`..`All Time`, query string params), `Out of Credits` modal, `Financial Summary`, `Quick Actions`, `Business Info`. |
| 4 | Warrants Management | `/pages/business/warrants` | Sidebar `Operations -> Warrants` | `VIDEO DIRECTLY OBSERVED` (list view); `NOT VISIBLE` (creation/import modals) | KPIs, 13-column searchable/sortable table, date filters. `+ New Warrant`, `Quick Sale`, and `Import` modals were not opened in the video. |
| 5 | Stock Dashboard | `/pages/business/stock-dashboard` | Sidebar `Operations -> Stock Dashboard [New]` | `VIDEO DIRECTLY OBSERVED` (paywall gate); `NOT VISIBLE` (unlocked workflows) | Blocked on unfunded account (`Unlock Stock Dashboard for free` via any credit purchase). Sub-workflows (`Tracking Returns`, `Pending Sales`, `Create Mkeka`, `Stock & Sales Tracking`, `Purchases`, `Pre-Purchases`, `Expenses`) are `VIDEO INFERRED` from Dashboard banner & Cashier toggles, and `REQUIRES LIVE WEBSITE VERIFICATION`. |
| 6 | Invoices / Documents | `/pages/business/invoices` | Sidebar `Operations -> Invoices` | `VIDEO DIRECTLY OBSERVED` (list view); `NOT VISIBLE` (`+ New Document`) | KPIs (`Documents`, `Billed`, `Balance Due`, `Receipts`), document type & status dropdowns, empty table. Supporting document types (`Invoice/Receipt/Proforma`) are `VIDEO INFERRED` from SMS Templates (`07:10`). |
| 7 | Customers Directory | `/pages/business/customers` | Sidebar `Operations -> Customers` | `VIDEO DIRECTLY OBSERVED` | Table with 1 record, `Add customer` modal (`Full name *`, `Phone *`, `Email`, `Notes`), `Import` / `Export selected` / `Export all` buttons. Subtitle states creating a warrant updates/adds customer by phone (`VIDEO DIRECTLY OBSERVED` text; backend behavior `REQUIRES LIVE WEBSITE VERIFICATION`). |
| 8 | Google Contacts Import | `/pages/business/google-contacts` | Sidebar `Operations -> Google Contacts [Import]` & `Business Settings` link | `VIDEO DIRECTLY OBSERVED` (landing view); `NOT VISIBLE` (OAuth & duplicate resolution modal) | Shows `Connection Status: Not connected`, 4-step workflow guide linking directly into `Customers` and `Bulk SMS`. |
| 9 | Customer Reviews | `/pages/business/reviews` | Sidebar `Operations -> Reviews` | `VIDEO DIRECTLY OBSERVED` | 4 rating/follow-up KPI cards and empty list; `Business Settings` (`06:32`) shows toggle `Allow customers to review service on the public warrant page` (`VIDEO DIRECTLY OBSERVED` link between modules). |
| 10 | Cashiers & Permissions | `/pages/business/cashiers` | Sidebar `Operations -> Cashiers` | `VIDEO DIRECTLY OBSERVED` | Table listing 1 cashier and 23 inline permission switches; live toggle test produced `Permission updated` toast and created `permission_updated` entries in `Activity`. `+ Add Cashier`, edit modal, impersonation icon, and actual cashier login UX are `NOT VISIBLE` / `REQUIRES LIVE WEBSITE VERIFICATION`. |
| 11 | Bulk SMS | `/pages/business/sms` | Sidebar `Operations -> Bulk SMS` | `VIDEO DIRECTLY OBSERVED` (`Compose & Send`); `NOT VISIBLE` (other 3 sub-tabs) | 3-step composer (`Message`, `Recipients` with `All`/`Gmail`/`Not Gmail` filters, `Preview & Safety Check`). `Campaigns`, `Message Logs`, `Buy SMS Credits` tabs and `Templates` picker were not opened. |
| 12 | WhatsApp Channel | `/pages/business/whatsapp` | Sidebar `Operations -> WhatsApp` | `VIDEO DIRECTLY OBSERVED` | Shows `0` WhatsApp credits, `Active` channel, `en / ewarrantenglish` template, `100 TZS` credit pricing, and `Customer Replies` table. |
| 13 | Support Chat | `/pages/business/support` | Sidebar `Operations -> Support` | `VIDEO DIRECTLY OBSERVED` | Conversation list + chat history with timestamps and read checkmarks; live sending was not tested (`REQUIRES LIVE WEBSITE VERIFICATION`). |
| 14 | Public Profile | `/pages/business/public-profile` | Sidebar `Operations -> Public Profile [Premium]` | `VIDEO DIRECTLY OBSERVED` (subscription gate); `NOT VISIBLE` (unlocked page) | Blocked (`Subscription required`); requires 1, 6, or 12-month package from `Credit Packages`. |
| 15 | Credits & Top-Up | `/pages/business/credits` | Sidebar `Billing -> Credits` | `VIDEO DIRECTLY OBSERVED` | Purchase forms for Warrant/Invoice (`70 TZS`, min `100`) and WhatsApp (`100 TZS`, min `100`) credits via `Selcom` / `TanQR`, plus `Credit History` ledger. Payment completion flow is `NOT VISIBLE`. |
| 16 | Credit Packages (Subscriptions) | `/pages/business/subscriptions` | Sidebar `Billing -> Credit Packages` | `VIDEO DIRECTLY OBSERVED` | 3 subscription tiers (`19,000` / `90,000` / `144,000 TZS`) bundling Warrant + SMS credits, Stock Dashboard, and Public Profile. Phone validation error + USSD push modal (`Tunasubiri malipo`) directly demonstrated (`04:38`–`05:02`). |
| 17 | Warrant Reports | `/pages/business/reports` | Sidebar `Billing -> Reports` | `VIDEO DIRECTLY OBSERVED` | Date-filtered detailed warranty ledger (`Export CSV`, 16 columns) plus 7 analytical cards/breakdowns. Historical sample record (`1` active AND `1` expired counter simultaneously on 1 record) `REQUIRES LIVE WEBSITE VERIFICATION`. |
| 18 | Activity / Special Notifications | `/pages/business/activity` | Sidebar `Billing -> Activity` | `VIDEO DIRECTLY OBSERVED` | Audit trail showing `login`, `logout`, `permission_updated`, and `credit_purchase_initiated` matching actions just performed earlier in the video! |
| 19 | Stores / Locations | `/pages/business/stores` | Sidebar `Settings -> Stores` | `VIDEO DIRECTLY OBSERVED` | Single-location default note, `Add Store` modal (including per-store warranty branding & logo upload), and `Merge Stores` modal (`MERGE` confirmation). |
| 20 | Business Settings | `/pages/business/profile` | Sidebar `Settings -> Business Settings` | `VIDEO DIRECTLY OBSERVED` | Profile fields, logo upload, cashier price/profit visibility toggles, `Maximum Past Sale Days`, notification channel/recipient defaults (`2 SMS segments` rule), and sidebar toggle for hidden `Warrant Products`. |
| 21 | Warrant Terms | `/pages/business/terms` | Sidebar `Settings -> Warrant Terms` | `VIDEO DIRECTLY OBSERVED` | Rich-text editor controlling default terms injected into new warrants. |
| 22 | Warrant Periods | `/pages/business/warrant-periods` | Sidebar `Settings -> Warrant Periods` | `VIDEO DIRECTLY OBSERVED` | Preset + custom day duration definitions (`7 Days`..`12 months`) consumed by warrant creation forms (`VIDEO INFERRED` from subtitle). |
| 23 | SMS Templates | `/pages/business/sms-templates` | Sidebar `Settings -> SMS Templates` | `VIDEO DIRECTLY OBSERVED` | Customizable `{{variable}}` templates for Warrant Created (Customer / Owner) and Invoice/Receipt/Proforma (Customer / Owner). |
| 24 | Sender ID Request | `/pages/business/sender-id` | Sidebar `Settings -> Sender ID` | `VIDEO DIRECTLY OBSERVED` (locked state) | Form locked until a Warrant or SMS package is purchased; tracks `Recent Requests & Replies`. |
| 25 | SMS Logs | `/pages/business/sms-logs` | Sidebar `Settings -> SMS Logs` | `VIDEO DIRECTLY OBSERVED` | Outbound SMS audit table (`PURPOSE`, `PHONE`, `MESSAGE`, `CREDITS`, `STATUS`, `RETRY`, `ERROR`, `DATE`, `ACTIONS`). |
| 26 | Warrant Products *(Conditional)* | *(Route NOT VISIBLE)* | Checkbox in `Business Settings` | `VIDEO DIRECTLY OBSERVED` (config toggle & Dashboard count `1`); `NOT VISIBLE` (page UI) | Hidden from sidebar by default (`Business Settings` at `06:26`); UI text states product autocomplete in Warrants and Invoices remains active even when the sidebar link is hidden. |
| 27 | Public Warranty Verification | *(Route NOT VISIBLE)* | Landing hero mockup & `{{verify_url}}` token | `VIDEO INFERRED` | Referenced via QR mockup on `/` (`08:04`) and `Public Link Opens` KPI on `Warrants` (`00:38`), but never opened directly in the video. |
| 28 | Cashier / Employee Portal | *(Same routes, permission-scoped — NOT VISIBLE)* | `Cashiers` switch icon or cashier login | `NOT VISIBLE` / `REQUIRES LIVE WEBSITE VERIFICATION` | Video only demonstrates the `Business owner` role; 23 permission switches imply scoped cashier views, requiring live verification. |

---

## 2. Demonstrated User Workflows & Cross-Module Dependencies

1. **Authentication & Credit Check Flow (`VIDEO DIRECTLY OBSERVED`):**
   - `/login` -> `/pages/business/dashboard` -> Automatic `Out of Credits` modal triggers whenever warrant credits are `0` (and re-triggers on date-filter page reloads).
2. **Customer & Marketing Pipeline (`VIDEO DIRECTLY OBSERVED` & `VIDEO INFERRED`):**
   - `Google Contacts` (`Connect Google` -> import) **or** `Customers` (`+ Add customer`) **or** `Warrants` creation -> populates `Customers` directory -> feeds `Bulk SMS` recipient selector (`My Customers` with `All` / `Gmail` / `Not Gmail` source filters).
3. **Delegation & Auditing Loop (`VIDEO DIRECTLY OBSERVED`):**
   - `Cashiers` (toggle permission switch -> `Permission updated` toast) -> immediately recorded in `Activity` (`permission_updated`, granted/revoked).
4. **Payment Initiation & Auditing Loop (`VIDEO DIRECTLY OBSERVED`):**
   - `Credit Packages` (`Lipia package` -> validation check -> Selcom USSD push modal `Tunasubiri malipo`) -> immediately recorded in `Activity` (`credit_purchase_initiated`).
5. **Credit/Subscription Paywall Architecture (`VIDEO DIRECTLY OBSERVED`):**
   - **One-time any credit purchase** unlocks `Stock Dashboard` permanently (`00:52`, `03:52`).
   - **Warrant or SMS package purchase** unlocks `Sender ID` request submission (`07:14`).
   - **Active 1/6/12-month subscription** unlocks `Public Profile` (`03:30`, `03:52`).
6. **Configuration-Driven Warrant & Notification Behavior (`VIDEO DIRECTLY OBSERVED`):**
   - `Business Settings` controls sidebar visibility (`Warrant Products`), cashier financial visibility (`buying price`, `profit`), default notification channel (`SMS Only` vs WhatsApp fallback), recipient scope (`Admin and Client`), past-sale day limits, and public review opt-in.
   - `Warrant Terms`, `Warrant Periods`, and `SMS Templates` provide defaults used when issuing warrants or invoices (`VIDEO INFERRED` execution since `+ New Warrant` / `+ New Document` were not submitted).

> [!NOTE]
> Seeing these sidebar routes and UI transitions confirms **frontend page structure only**. No HTTP endpoints, payload formats, auth token mechanisms, or server-side RBAC checks can be inferred from video frames alone.
