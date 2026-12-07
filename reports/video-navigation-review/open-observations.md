# Open Observations & Verification Backlog

- **Source Video:** `Recording 2026-11-25 014140.mp4` (`00:08:19`)
- **Purpose:** Document notable behaviors, unanswered questions, unvisited flows, and items that cannot be verified from video observation alone.

---

## 1. Notable Behaviors & Anomalies (`VIDEO DIRECTLY OBSERVED`)

1. **Mobile Money Number Validation Behavior (`04:38`–`05:02`):**
   - On `/pages/business/subscriptions`, entering `[REDACTED_PHONE_PREFIX_06]` triggered a red error toast: `"Payment phone must be a valid Tanzanian mobile number."`
   - Entering `[REDACTED_PHONE_PREFIX_07]` succeeded and opened the `"Tunasubiri malipo"` USSD push modal (`19,000 TZS` for `1 Month Subscription`), logging `credit_purchase_initiated` in `Activity`.
   - **Question (`REQUIRES LIVE WEBSITE VERIFICATION`):** Which Tanzanian mobile prefixes and formats (`06x`, `07x`, `255...`, `+255...`) does the validator accept/reject across `/credits` and `/subscriptions`? Rejecting a valid Tanzanian `061...` prefix in mobile checkout could block Halotel customers if overly strict.

2. **Recurring `Out of Credits` Modal on Dashboard Filter Reload (`00:06`, `00:20`):**
   - Dismissing the `Out of Credits` modal on `/pages/business/dashboard` and then selecting `Yesterday` reloaded the page with query params (`?date_filter=yesterday&...`) and immediately re-triggered the blocking modal.
   - **Mobile UX Consideration (`VIDEO INFERRED`):** On Flutter mobile, showing a blocking dialog on every date-filter change when balance is `0` would degrade usability; consider a persistent dismissible banner or per-session modal state once confirmed with product requirements.

3. **Warrant Detail Report Summary Counter Anomaly (`05:14`–`05:22`):**
   - On `/pages/business/reports`, the single displayed warrant record (`Status: active`) appeared alongside summary cards showing **both** `ACTIVE: 1` **and** `EXPIRED: 1` despite `RECORDS: 1` and `UNITS: 1`.
   - **Question (`REQUIRES LIVE WEBSITE VERIFICATION`):** Is `EXPIRED: 1` triggered because `Expiry` (`11/18/2026`) was in the past relative to recording date (`11/25/2026`) while `Status` in the database remained `"active"` (no automatic status cron), or is it a counting bug?

4. **Mixed-Language (English/Swahili) Copy Across Screens:**
   - Core navigation, tables, and most form labels are English, whereas promotional banners (`Stock Dashboard ni bure...`), checkout modals (`Tunasubiri malipo / Angalia simu yako / Lipia package`), balance warnings (`Hakikisha namba unayoweka ina salio la kutosha`), and default terms/SMS templates are Swahili.
   - **Question:** Will the Flutter mobile app support explicit locale switching (EN / SW) or mirror this hybrid copy?

5. **Hidden `Warrant Products` Module (`06:26`):**
   - `Business Settings` includes an unchecked setting: `"Show Warrant Products menu item in the sidebar"` (`"Hidden by default. This only controls the sidebar link; autocomplete in warrants and invoices still works."`).
   - **Question (`REQUIRES LIVE WEBSITE VERIFICATION`):** What full CRUD functionality lives on the `Warrant Products` page when enabled, and how does it relate to `Stock Dashboard` products (`Manage Stock Products` vs `View Products`)?

6. **Different Unlock Criteria Across Three Locked Features:**
   - `Stock Dashboard`: unlocked permanently by buying **any** SMS, Warrant, or WhatsApp credit once (`00:52`).
   - `Sender ID`: locked until buying **at least one Warrant or SMS package** (`07:14`) — unclear if WhatsApp credits count or if single credit top-ups vs subscription packages differ.
   - `Public Profile`: requires an active **1, 6, or 12-month subscription** (`03:30`, `03:52`).
   - **Question (`REQUIRES LIVE WEBSITE VERIFICATION`):** Confirm exact backend entitlement flags and whether mobile users will purchase credits/packages inside the app (e.g., Selcom USSD push / TanQR / Google Play Billing policy considerations!).

7. **Cross-Boundary `Activity` Back Link (`05:40`):**
   - `/pages/business/activity` shows a top-right button `<- Back to Stock Dashboard` even when accessed directly from `Billing -> Activity` while Stock Dashboard is locked.

8. **PWA `Install App` Prompt (`07:48`):**
   - A floating `Install App` button sits over the bottom-right corner on desktop (sometimes overlapping pagination/Send Campaign controls, e.g., at `02:44` and `03:56`). In native Flutter, this PWA button is inapplicable.

---

## 2. Entry Points Observed But NOT Executed (`NOT VISIBLE` in Video)

The following buttons, tabs, links, and modals appeared in the video without being opened or submitted:

- **Authentication:** `Forgot password?` flow; `Register as Business Owner` registration form.
- **Dashboard & Warrants:** `+ New Warrant` modal/page; `Quick Sale` modal/page; `Import` warrants modal; `Columns` dropdown & table row `ACTIONS` menu on `Warrants`.
- **Invoices:** `+ New Document` creation flow (Invoice / Receipt / Proforma); `All document types` and `All statuses` dropdown options; row `ACTIONS`.
- **Customers:** `Add customer` form submission; row View (`eye`) and Edit (`pencil`) actions; `Import` / `Export selected` / `Export all`.
- **Google Contacts:** `Connect Google` OAuth consent flow; duplicate-handling configuration (`Import Contacts` card).
- **Cashiers:** `+ Add Cashier` creation modal; row edit (`pencil`) and impersonation/switch (`door-arrow`) buttons.
- **Bulk SMS:** `Campaigns` tab; `Message Logs` tab; `Buy SMS Credits` tab; `Templates` selector; `Custom` recipient entry tab; `Send Campaign` confirmation/execution.
- **Credits & Subscriptions:** `Pay via Mobile Money` / `Pay by Card, Bank or Mobile Money` card/bank flows on `/credits` and `/subscriptions`; payment completion polling/webhook update in `Tunasubiri malipo`.
- **Support:** Sending a new message in `/pages/business/support`.
- **Public Verification:** Navigating to an actual `/verify/...` URL to inspect the customer-facing warranty card, QR code, and review submission widget.

---

## 3. Impossible to Determine From Video Alone (`REQUIRES LIVE WEBSITE VERIFICATION`)

1. **Mobile API Authentication & Transport Contracts:** No network requests, headers, cookies, JWT/session tokens, refresh flows, or mobile endpoints are visible in screen recordings.
2. **Unlocked `Stock Dashboard` Sub-Modules:** The video's account had not purchased credits, so all stock inventory, sales, pending sales, returns, `Mkeka` (sheet/ledger), purchases, pre-purchases, stock transfers, and expense screens remain uninspected in live UI.
3. **Unlocked `Public Profile` Module:** Appearance, shareable URL format, editable fields, and public visibility behavior remain unseen.
4. **Cashier / Employee Experience:** All 8 minutes used a `Business owner` session. How each of the 23 cashier permissions affects sidebar visibility, page access, `Business Settings` price/profit masking (`Show buying price`, `Show profit`), and store scoping must be tested under an actual cashier login.
5. **Multi-Store Behavior:** The demo account had `0` stores created (`"With no stores, the business behaves as a single location"`). Store switcher UI, store-scoped filtering, and cashier-to-store assignment were not visible.
6. **Pagination & High-Volume Behavior:** All tables observed had `0`–`2` rows (except `Activity`, ~10 rows visible); page-2 navigation, sorting server vs client behavior, and Bulk SMS `Select all` across `>60` contacts cannot be determined from this video.
7. **2 SMS Segment Rule Verification:** `Business Settings` states `"One warrant credit includes up to 2 SMS segments. Extra SMS segments cost 0.5 warrant credits each."` Server-side credit deduction calculations require official backend specs or authorized live verification.

---

## 4. Recommended Next Verification Actions *(Out of Scope for Task 002A)*

1. Obtain official backend API documentation and mobile auth specification from the project owner/backend team before writing Flutter networking/auth code.
2. Conduct an authorized live walkthrough using:
   - A funded Business Owner account (with Stock Dashboard, active subscription, and multiple stores) to inspect unlocked stock, invoices, warrant creation, and public profile flows.
   - A Cashier account with restricted permissions to verify both UI hiding and backend authorization enforcement.
3. Clarify Tanzanian phone-number validation rules on Selcom mobile-money forms (`06x` vs `07x`) and Google Play billing rules if in-app digital credit/subscription purchases are planned for Android.
