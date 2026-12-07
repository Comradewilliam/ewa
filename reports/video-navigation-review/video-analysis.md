# Video Navigation Analysis — eWarrant Web Application

- **Source Video:** `Recording 2026-11-25 014140.mp4` (read-only external reference; not committed)
- **Format / Container:** MP4 (`H.264 / AVC1` video, `MP4A` audio at 192 kbps)
- **File Size:** 462 MB (485,411,645 bytes)
- **Duration:** `00:08:19` (499 seconds)
- **Resolution & Frame Rate:** `1920 x 944` pixels, `30.00 fps` (14,970 video frames)
- **Audio Narration:** None — full-file PCM extraction (`Audio Max Amplitude: 0 / 32768`) confirmed the audio track is completely silent throughout.
- **Session Date Visible in UI / Media:** November 25, 2026 (`01:33`–`01:41` local time)
- **Account Type Demonstrated:** Business Owner (`[REDACTED_OWNER_NAME]`, role label `Business owner`, business `[REDACTED_BUSINESS_NAME]`)

> [!IMPORTANT]
> **Evidence & Scope Guardrails:** All findings in this report classify behavior strictly as **VIDEO DIRECTLY OBSERVED**, **VIDEO INFERRED**, **NOT VISIBLE**, or **REQUIRES LIVE WEBSITE VERIFICATION**. A visible URL change or UI transition demonstrates frontend routing/UI state only and does **not** prove specific backend API endpoints, schemas, or server-side authorization rules. All personal names, phone numbers, customer records, and product/serial details have been replaced with neutral placeholders.

---

## 1. Inspection Methodology

1. **Audio Inspection:** The full audio stream was extracted to 16 kHz mono PCM and scanned across every sample (`Max Amplitude: 0 / 32768`), confirming zero spoken narration or system sound effects.
2. **Full-Duration Frame Extraction:** Because `ffmpeg` was not installed in the analysis environment, VLC (`--video-filter=scene`) extracted timestamped PNG frames at 2-second intervals (`--scene-ratio=60` at 30 fps) across 8 parallel time segments covering `00:00` to `08:19`, yielding **237 frames**.
3. **Transition Indexing & Visual Verification:** Every consecutive frame pair was compared via downsampled pixel diffing (`frame_ocr_index`) to locate every screen transition, scroll, modal, toast, and dropdown event, followed by direct visual inspection of all unique screens, transitions, and scrolled regions.

---

## 2. Executive Summary of the Recording

The 8-minute-19-second recording is a systematic top-to-bottom walkthrough of the authenticated eWarrant Business Owner web portal (`https://ewarrant.co.tz/pages/business/*`), beginning at `/login` (`00:00`), traversing every visible sidebar item from `Dashboard` down to `SMS Logs`, testing select interactive actions (date filtering, customer creation modal, cashier permission toggles, mobile money subscription checkout initiation, and PWA install prompt), logging out (`07:56`), and concluding on the public landing page (`08:04`–`08:19`).

Key takeaways (`VIDEO DIRECTLY OBSERVED`):
- **23 visible sidebar navigation entries** organized into four groups (**OVERVIEW**, **OPERATIONS**, **BILLING**, **SETTINGS**), plus a **hidden conditional sidebar module** (`Warrant Products`) controlled by a checkbox in `Business Settings`.
- **Credit & Subscription Gating:** Three areas display explicit access/action locks on an unfunded test account: `Stock Dashboard` (unlocked permanently by a single credit purchase), `Public Profile` (requires an active 1/6/12-month subscription), and `Sender ID` (locked until at least one Warrant or SMS package is purchased).
- **Bilingual UI (English + Swahili):** System chrome, navigation, and table headers are primarily in English, while promotional banners, payment checkout instructions, default warrant terms, and default SMS templates mix or use Swahili extensively.
- **PWA Integration:** A persistent bottom-right `Install App` floating button appears on all observed pages (public and authenticated) and triggers the browser's native PWA install modal (`07:48`).

---

## 3. Navigation Hierarchy Observed (`VIDEO DIRECTLY OBSERVED`)

```text
eWarrant Web Portal
├── Public Entry Routes
│   ├── /                                  (Public marketing landing page)
│   └── /login                             (Phone + Password login; links to Forgot password & Business Owner registration)
└── Authenticated Business Owner Shell (/pages/business/*)
    ├── [OVERVIEW]
    │   └── Dashboard                      (/pages/business/dashboard)
    ├── [OPERATIONS]
    │   ├── Warrants                       (/pages/business/warrants)
    │   ├── Stock Dashboard        [New]   (/pages/business/stock-dashboard)
    │   ├── Invoices                       (/pages/business/invoices)
    │   ├── Customers                      (/pages/business/customers)
    │   ├── Google Contacts     [Import]   (/pages/business/google-contacts)
    │   ├── Reviews                        (/pages/business/reviews)
    │   ├── Cashiers                       (/pages/business/cashiers)
    │   ├── Bulk SMS                       (/pages/business/sms)
    │   ├── WhatsApp                       (/pages/business/whatsapp)
    │   ├── Support                        (/pages/business/support)
    │   └── Public Profile     [Premium]   (/pages/business/public-profile)
    ├── [BILLING]
    │   ├── Credits                        (/pages/business/credits)
    │   ├── Credit Packages                (/pages/business/subscriptions)
    │   ├── Reports                        (/pages/business/reports)
    │   └── Activity                       (/pages/business/activity)
    ├── [SETTINGS]
    │   ├── Stores                         (/pages/business/stores)
    │   ├── Business Settings              (/pages/business/profile)
    │   ├── Warrant Terms                  (/pages/business/terms)
    │   ├── Warrant Periods                (/pages/business/warrant-periods)
    │   ├── SMS Templates                  (/pages/business/sms-templates)
    │   ├── Sender ID                      (/pages/business/sender-id)
    │   └── SMS Logs                       (/pages/business/sms-logs)
    ├── [CONDITIONAL / HIDDEN BY DEFAULT]
    │   └── Warrant Products               (Toggled via Business Settings checkbox; route NOT VISIBLE in video)
    └── [SIDEBAR FOOTER & CHROME]
        ├── User Profile Card              (Initials avatar, [REDACTED_OWNER_NAME], role "Business owner")
        ├── Logout                         (Terminates session -> redirects to /login)
        ├── Sidebar Collapse Toggle (<)
        └── Floating "Install App" Button  (Triggers browser PWA install prompt)
```

---

## 4. Detailed Module & Screen Walkthrough

### 4.1 Authentication (`/login`, `00:00`–`00:05`)
- **UI Elements (`VIDEO DIRECTLY OBSERVED`):** Branded gradient card (`Electronic Warrants Management System`) with `Phone Number` input (pre-filled `[REDACTED_OWNER_PHONE]`), `Password` input with visibility eye icon, `Login` button, `Forgot password?` link, and `Don't have an account? Register as Business Owner` link.
- **Transition (`00:02`–`00:06`):** Clicking `Login` displays `Loading...` inside the button, then renders an inline green alert `@ Login successful` before redirecting to `/pages/business/dashboard`.

### 4.2 Dashboard (`/pages/business/dashboard`, `00:06`–`00:36`)
- **Blocking Notice Modal (`VIDEO DIRECTLY OBSERVED`):** Immediately on load (`00:06`) and again after applying the `Yesterday` date filter (`00:20`), an **Out of Credits** modal overlays the screen (`"You have no warrant credits left. Buy warrant credits to issue warranties and resend warrant SMS. SMS credits remain separate for marketing SMS."` + `Buy Credit` CTA + close `X`).
- **Header & Banners:** Page title `Dashboard`, active business label `[REDACTED_BUSINESS_NAME]`, quick buttons (`Buy Warrant Credits`, `Buy SMS Credits`, `+ New Warrant`), promotional Stock Dashboard unlock banner (`Stock Dashboard ni bure – nunua credits mara moja tu` listing sub-features `Tracking Returns`, `Pending Sales`, `Create Mkeka`, `Stock & Sales Tracking`), and an inline warning banner when WhatsApp credits equal `0`.
- **Date Filtering:** Preset pills (`Today`, `Yesterday`, `This Month`, `Last Month`, `This Year`, `Last Year`, `All Time`) plus start/end date pickers and `Apply` button. Selecting `Yesterday` reloads the URL with query parameters `?date_filter=yesterday&date_from=2026-11-25&date_to=2026-11-25` (`VIDEO DIRECTLY OBSERVED`).
- **KPIs & Summary Sections:** Top 4 colored KPI cards (`Warrants`, `Active`, `SMS Credits` with `+ Top up`, `Warrant Credits` with `+ Top up`); `Financial Summary` (`Recorded Sales`, `Issued Warrants`, `Average Sale`, `Credit Purchases`, `View Financial Reports`); `Quick Actions` (`+ New Warrant`, `New Sale`, `Buy Warrant Credits`, `Buy SMS Credits`, `View Warrants`, `Cashiers`); and `Business Info` (`Warrant Products: 1`, `Cashiers: 1`, `Business Settings` button).

### 4.3 Operations Modules (`00:38`–`03:36`)
1. **Warrants (`/pages/business/warrants`, `00:38`–`00:50`):**
   - Header actions: `Import`, `Quick Sale`, `+ New Warrant`.
   - Same date filter bar as Dashboard (`Today`–`All Time` + custom dates + `Apply`).
   - 5 KPI cards: `Warrants`, `Created`, `Active (expired)`, `Recorded Sales (TZS)`, `Public Link Opens (today · unique)`.
   - Asynchronous table loads (`Loading...` -> `No data found` for Today) with `Search...`, sort selector (`Default order`), sort direction button, `Columns` toggle menu, page size selector (`20`), and 13 columns (checkbox, `#`, `CUSTOMER`, `PHONE`, `PRODUCT`, `USER NOTES`, `QTY`, `PRICE`, `ISSUED DATE`, `EXPIRES`, `STATUS`, `LINK OPENS`, `ACTIONS`).
2. **Stock Dashboard (`/pages/business/stock-dashboard`, `00:52`–`01:06`):**
   - On this account (`0` warrant credits, no prior credit purchase), shows an unlock gate: `Unlock Stock Dashboard for free` with `Buy Credits` button and Swahili note explaining one-time credit purchase unlocks stock, sales, purchases, returns, expenses, and reports permanently without subscription fees.
3. **Invoices (`/pages/business/invoices`, `01:08`–`01:12`):**
   - Header action `+ New Document`.
   - 4 KPI cards (`Documents`, `Billed`, `Balance Due`, `Receipts` in TZS).
   - Two dropdown filters (`All document types`, `All statuses`), search/sort/columns/page-size controls, and table (`NUMBER`, `TYPE`, `CUSTOMER`, `ISSUE DATE`, `TOTAL`, `BALANCE`, `STATUS`, `ACTIONS`). Empty in this session.
4. **Customers (`/pages/business/customers`, `01:14`–`01:38`):**
   - Header actions: `Export selected`, `Export all`, `Import`, `+ Add customer`.
   - Helper subtitle confirms auto-sync behavior: creating a warrant adds/updates a customer matched by phone number (`VIDEO DIRECTLY OBSERVED` UI copy).
   - Table displays 1 customer record (`NAME`, `PHONE`, `EMAIL`, `WARRANTS`, `LAST WARRANTY`, `NOTES`, View eye icon, Edit pencil icon).
   - Clicking `+ Add customer` (`01:32`) opens a modal with `Full name *`, `Phone *`, `Email (Optional)`, `Notes`, and `Save`. Closed without saving.
5. **Google Contacts (`/pages/business/google-contacts`, `01:40`–`01:52`):**
   - Dedicated OAuth/import workflow page with `View Customers`, `Connect Google`, `Send Bulk SMS`, `Connection Status` card (`Not connected`), `How it works` 4-step guide (`Connect Google` -> `Choose duplicate handling` -> `Import into Customers` -> `Send Marketing SMS`), Bulk SMS shortcut card, `Import Contacts` section, and `Data Use` policy summary (`Read the Privacy Policy`).
6. **Reviews (`/pages/business/reviews`, `01:54`–`02:00`):**
   - `Customer Reviews` with 4 KPI cards (`Average Rating`, `Reviews`, `Needs Follow-up`, `Contact Allowed`) and empty-state text (`No customer reviews yet.`).
7. **Cashiers (`/pages/business/cashiers`, `02:02`–`02:36`):**
   - `+ Add Cashier` button and searchable/sortable table (`NAME`, `PHONE`, `STORES`, `STATUS`, `PERMISSIONS`, plus row action buttons for cashier impersonation/switch and edit).
   - Shows **23 granular inline permission toggle switches** per cashier row: `Create Warrant`, `View Warrants`, `Export Warrants`, `Create Invoice`, `View Invoices`, `Export Invoices`, `Send Marketing Sms`, `Purchase Credits`, `View Financial Reports`, `View Products`, `View Stock`, `Manage Stock Products`, `View Purchases`, `Approve Pre Purchases`, `View Sales`, `Create Sales`, `Create Returns`, `Manage Expenses`, `View Activity Logs`, `View Sms Logs`, `Manage Sms Templates`, `Manage Warranty Terms`, `Manage Business Profile`.
   - At `02:14` and `02:18`, toggling `Send Marketing Sms` ON and back OFF immediately triggers green toast notifications (`Permission updated`).
8. **Bulk SMS (`/pages/business/sms`, `02:38`–`02:56`):**
   - Banner (`Bulk SMS command center`), 3 KPI cards (`SMS Credits`, `Sent This Month`, `Total Campaigns`), and 4 horizontal navigation tabs (`Compose & Send`, `Campaigns`, `Message Logs`, `Buy SMS Credits`).
   - `Compose & Send` features a 3-step workspace:
     1. `MESSAGE`: `Templates` button, `Campaign Name (optional)`, `Message *`, live character/segment/credit counters (`0 / 160 Characters`, `1 SMS Per recipient`, `0 Total credits`).
     2. `RECIPIENTS`: `My Customers` vs `Custom` tabs, search, `Select page`, `Select all`, `Clear`, source filter chips (`All`, `Gmail`, `Not Gmail`), and paginated recipient list (`60 contacts per page`).
     3. `PREVIEW & SAFETY CHECK`: live preview box, `Recipients`, `Credits needed`, `Balance`, and persistent bottom `Send Campaign` action bar.
9. **WhatsApp (`/pages/business/whatsapp`, `02:58`–`03:20`):**
   - Header buttons `+ New Warrant`, `Buy Credits`.
   - 4 KPI cards (`WhatsApp Credits`, `Channel Status: Active`, template language/name `en / ewarrantenglish`, rate `100 TZS | Per Credit | Min 100`).
   - `Customer Replies` table (`Refresh`, search, `Received` dropdown, sort, `Columns`, columns: `RECEIVED`, `FROM`, `REPLY`, `WARRANT`, `SERIAL/IMEI`, `TYPE`).
10. **Support (`/pages/business/support`, `03:22`–`03:28`):**
    - Two-pane in-app chat messaging UI between business owner and support agent (`[REDACTED_SUPPORT_AGENT]`) with message timestamps, double-check delivery/read indicator, emoji button, text composer (`Type a message`), and send button.
11. **Public Profile (`/pages/business/public-profile`, `03:30`–`03:36`):**
    - Gated behind subscription (`Subscription required — Activate a package to use Public Profile`) with `View Packages` button and explanation of 1/6/12-month packages.

### 4.4 Billing, Reports & Audit (`03:40`–`05:48`)
1. **Credits (`/pages/business/credits`, `03:40`–`03:50`):**
   - 3 balance cards (`Available Warrant/Invoice Credits`, `SMS Credits` pointing to Bulk SMS, `WhatsApp Credits`).
   - Two side-by-side purchase cards (`Buy Warrant/Invoice Credits` at `70 TZS` per credit, min `100`; `Buy WhatsApp Credits` at `100 TZS` per credit, min `100`), displaying `Active provider: Selcom`, MNO list (`M-Pesa, Tigo Pesa, Airtel Money, or Halopesa`), phone number input, `Pay via Mobile Money`, and `Pay by Card, Bank or Mobile Money` (`Selcom/TanQR`).
   - Below: `Credit History` table (`ACTION`, `AMOUNT`, `BEFORE`, `BALANCE`, `DATE`) showing initial `+1` adjustment and `-1` usage.
2. **Credit Packages (`/pages/business/subscriptions`, `03:52`–`05:12`):**
   - Three package cards: `1 Month Subscription` (`TZS 19,000`, `50 Warrant` + `100 SMS`), `6 Months Subscription` (`TZS 90,000`, `Popular`, `350 Warrant` + `750 SMS`), `12 Months Subscription` (`TZS 144,000`, `900 Warrant` + `2,000 SMS`), each with phone number input (`Namba ya malipo`), `Lipia package`, and `Card, Bank au Mobile Money`.
   - **Live Checkout Validation & USSD Push Test (`04:38`–`05:10`):** Entering `[REDACTED_PHONE_PREFIX_06]` triggered red error toast `"Payment phone must be a valid Tanzanian mobile number."` Entering `[REDACTED_PHONE_PREFIX_07]` and clicking `Lipia package` opened modal `"Tunasubiri malipo / Angalia simu yako — Payment request ya 19,000 TZS imetumwa kwa 1 Month Subscription"` with spinner and `Funga` close button.
3. **Reports (`/pages/business/reports`, `05:14`–`05:38`):**
   - `Warrant Reports` (`[REDACTED_BUSINESS_NAME] - warranty activity only`), date presets (`Today`, `Last 7 Days`, `Last 30 Days`, `This Year`) + `From/To` + `Apply` + reset `X`.
   - `Warrant Detail Report` with `Export CSV`, 6 inline summary counters (`RECORDS`, `UNITS`, `WARRANT VALUE`, `UNIQUE CUSTOMERS`, `ACTIVE`, `EXPIRED`), and 16-column record table (`Date`, `Branch`, `Customer`, `Phone`, `Customer Type`, `Region`, `Gender`, `Product`, `Qty`, `Unit Price`, `Warrant Value`, `IMEI/Serial`, `Expiry`, `Period`, `Status`, `Created By`).
   - Analytics cards & horizontal breakdown bars: `Warrants`, `Units Covered`, `Unique Customers`, `Average Warrant Value`, `Top Warrant Products`, `Gender Analysis`, `Customer Type`, `Store Performance`, `Region Analysis`, `Warrant Credit Flow`, and `Monthly Warrant Trend`.
4. **Activity (`/pages/business/activity`, `05:40`–`05:48`):**
   - Header `Special Notifications` with `<- Back to Stock Dashboard` button and `Activity Logs` audit table (`Date`, `User`, `Action`, `Description`).
   - Logged actions observed: `login`, `logout`, `permission_updated` (both granted & revoked from `02:14`/`02:18`), and `credit_purchase_initiated` (`Selcom credit purchase: 100 SMS + 50 Warrant + 1 month subscription for 19,000 TZS` from `05:02`).

### 4.5 Settings & Logs (`05:50`–`07:54`)
1. **Stores (`/pages/business/stores`, `05:50`–`06:24`):**
   - Empty state explains single-location default behavior; actions `Merge Stores` and `+ Add Store`.
   - `Add Store` modal (`06:02`): `Name *`, `Phone`, `Address`, `Active` checkbox, `Use store name and logo on warrants` checkbox, `Store Logo (optional)` upload (`PNG`, max 2 MB), `Sort order`.
   - `Merge Stores` modal (`06:12`): `Source store to merge from`, `Destination store to keep`, confirmation field (`Type MERGE to confirm`), `Merge Stores` button; explains migration of transactions, stock rows, warrants, invoices, sales, purchases, returns, expenses, SMS logs, and cashier assignments.
2. **Business Settings (`/pages/business/profile`, `06:26`–`06:34`):**
   - Form fields: `Business Name *`, `Phone`, `SMS Notification Number`, `Email`, `Business Logo` upload, `Record new warranty transactions as sales by default`, **`Show Warrant Products menu item in the sidebar`** (unchecked by default), `Show buying price to cashiers and other users`, `Show profit to cashiers and other users`, `Maximum Past Sale Days` (default `3`, `-1` disables limit), `Default Warrant Customer Notification` (`SMS Only`), `Default Warrant Notification Recipients` (`Admin and Client`; helper notes `One warrant credit includes up to 2 SMS segments. Extra SMS segments cost 0.5 warrant credits each.`), `Address`, `Show business name on warrant cards`, `Allow customers to review service on the public warrant page`, `Save` button, and a `Google Contacts` shortcut card (`Open Google Contacts Import`).
3. **Warrant Terms (`/pages/business/terms`, `06:36`–`06:52`):**
   - Rich-text editor (`Default Warrant Terms`) prefilled with structured Swahili device warranty clauses and `Save Terms`.
4. **Warrant Periods (`/pages/business/warrant-periods`, `06:54`–`07:02`):**
   - Configurable list (`7 Days`, `14 Days`, `1 month / 30 days`, `3 months / 90 days`, `6 months / 180 days`, `12 months / 365 days`) with per-item delete buttons, `Preset` dropdown + `+ Add Preset`, and `Custom label` + `Days` + `+ Add Custom`.
5. **SMS Templates (`/pages/business/sms-templates`, `07:04`–`07:12`):**
   - Four customizable templates with `{{variable}}` tokens: `Warrant Created (to Customer)` (`Custom` badge + `Reset to Default`), `Warrant Created (to Business Owner)` (`Default`), `Invoice/Receipt/Proforma (to Customer)` (`Default`), and `Invoice/Receipt/Proforma (to Business Owner)` (`Default`).
6. **Sender ID (`/pages/business/sender-id`, `07:14`–`07:20`):**
   - Displays lock notice (`Sender ID requests are locked. Buy at least one Warrant or SMS package before requesting a Sender ID.`), request form (`Full Business Name *`, `Preferred Sender Name * (11 characters max)`, `Is the business registered? *`, `Does the business have a stamp? *`, `Submit Request`), and `Recent Requests & Replies` panel (`No requests submitted yet.`).
7. **SMS Logs (`/pages/business/sms-logs`, `07:22`–`07:54`):**
   - Searchable/sortable log table (`#`, `PURPOSE`, `PHONE`, `MESSAGE`, `CREDITS`, `STATUS`, `RETRY`, `ERROR`, `DATE`, `ACTIONS`) displaying two historical warrant SMS records (`Status: sent`).
   - At `07:48`, user clicks floating `Install App` -> Chrome native `"Install app — Electronic Warrants ewarrant.co.tz"` dialog -> `Cancel` (`07:52`).

### 4.6 Logout & Public Landing Page (`07:56`–`08:19`)
- Clicking `Logout` returns to `ewarrant.co.tz/login` (`07:56`).
- User edits the browser address bar to `https://ewarrant.co.tz` (`07:58`–`08:02`) and scrolls through the public marketing site (`08:04`–`08:19`), showing top nav (`Features`, `Operations`, `How it works`, `WhatsApp API`, `Reviews`, `Login`, `Register`), hero section (`Digital warranty certificates that build trust`, `352+ Active businesses`, `4.9/5 Average review rating`, smartphone warranty card preview with QR code, `Get started`, `Sign in`), `Capabilities` cards (`QR verification`, `SMS notifications`, `PDF & PNG export`, `Teams & roles`, `WhatsApp Cloud API`), and `Operations Suite` (`More than warranty certificates`).
