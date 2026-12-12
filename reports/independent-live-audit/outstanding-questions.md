# Outstanding Questions & Requirements for Backend / Client

## 1. Security & Authorization Fixes Needed on Backend
1. **Redact Profit & Cost Metrics for Cashiers in `GET /api/warrants/list`:** When `view_financial_reports = 0` and `show_profit_to_users = 0`, why does `GET /api/warrants/list` still return `estimated_credit_revenue_tzs`, `estimated_sms_cost_tzs`, `estimated_profit_tzs`, `warrant_unit_price_tzs`, and `main_wallet_avg_cost_tzs`? Will the mobile API enforce field-level redaction?
2. **Align `GET /api/stores/list` with Page Authorization:** `/pages/business/stores` returns `403` to Cashiers, while `GET /api/stores/list` returns `200`. Is store listing intentionally public to Cashiers for branch selection, or an oversight?
3. **Role-Aware `/api/notifications/state` Links & Cashier `.bottom-nav`:** Why do Cashier `notifications` payloads return `/pages/business/...` hrefs that yield `403`/`402`, and why does the mobile `.bottom-nav` show `Credits` to Cashiers without `purchase_credits`?
4. **Public Verification PII Exposure (`/verify?id={uuid}`):** Is exposing full customer name, customer phone number, and unit price publicly without authentication intentional business behavior?

## 2. Multi-Store & Unlocked Functionality Requirements
5. **Multi-Store Test Configuration:** Because the test business currently has `0` stores (`store_ids: []`), please provision a test business with **2+ active branches** and a multi-store vs single-store Cashier to verify store switching, `Merge Stores`, and branch-scoped filtering.
6. **Unlocked Stock Dashboard & Public Profile Specs:** Please provide an unlocked/funded test account (or API documentation) so `Stock Dashboard`, `Quick Sale`, `Stock Receipts`, `Public Profile`, and `Create Invoice` can be verified.
7. **Testing Credits & Sandbox Checkout:** Please provide test Warrant/Invoice, SMS, and WhatsApp credits plus safe Selcom test instructions to verify transaction flows and credit deduction.

## 3. Mobile Architecture & Policy Questions
8. **Mobile REST API vs Web Endpoints:** The live website uses session cookies + `x-csrf-token` against `/api/*` routes (`warrants/list`, `customers/list`, `cashiers/list`, `credits/transactions`, etc.). Confirm how mobile `/api/v1/*` maps to these capabilities.
9. **Branding Drift (`#267568` vs `#1E3675`):** Confirm `#1E3675` / `#F8D800` / `Barlow` is the authoritative branding (`app.css` and `manifest.php` still retain `#267568` teal).
10. **Customer vs Cashier Financial Fields:** Confirm exact rules for `buying_price`, `profit`, and `sale_past_days_limit` (`3` days default, 30-day cashier warrant edit lock).
