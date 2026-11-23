# Roles & Permissions Architecture Matrix

## 1. Document Scope

This document details the user roles, access control mechanisms, and permission boundaries identified on the eWarrant platform.

---

## 2. Identified User Roles

The platform recognizes three distinct user roles:

1. **Business Owner:** The primary account holder who registered the business. Has global administrative authority across all branches, financials, billing, employee assignments, and business settings.
2. **Cashier / Employee:** Secondary staff members provisioned by the Business Owner. Intended for counter operations (issuing warrants, recording sales, viewing inventory) and scoped strictly to assigned store branches.
3. **Public Consumer / Verification Agent:** Unauthenticated external users who scan QR codes or open verification links to confirm product authenticity.

---

## 3. Role-Based Permissions Matrix

The table below outlines permissions across all 14 business modules, distinguishing between **Verified Behavior** (observed in code/HAR/screenshots) and **Assumed / Inferred Rules** (standard business logic requiring backend confirmation):

| Module / Action | Public | Cashier | Business Owner | Evidence Basis & Verification Status |
| :--- | :---: | :---: | :---: | :--- |
| **Verify Public Warranty QR** | ✅ | ✅ | ✅ | **Verified** (`verify.php`, unauthenticated public access). |
| **Login via Phone Number** | ❌ | ✅ | ✅ | **Verified** (`login.html`, unified login entry). |
| **Self-Service Registration** | ❌ | ❌ | ✅ | **Verified** (`register.php`, registers Business Owners only). |
| **View Executive Dashboard** | ❌ | ✅ *(Branch Scoped)* | ✅ *(Global & Branch)* | **Verified** (`dashboard.html`, `app.js` store context). |
| **Issue New Warranty** | ❌ | ✅ | ✅ | **Verified** (`create-warrant.php`, core counter capability). |
| **View Warranties List** | ❌ | ✅ *(Assigned Stores)* | ✅ *(All Stores)* | **Verified** (`warrants.php`, store filtering). |
| **Stock Dashboard (Overview)** | ❌ | ⚠️ *(Read-Only)* | ✅ | **Inferred** (Cashier needs stock counts; Owner adjusts pricing/SKU). |
| **Adjust Stock (Stock In/Out)**| ❌ | ⚠️ *(Needs Approval)* | ✅ | **Assumed** (Requires backend permission confirmation). |
| **Record Quick Sale** | ❌ | ✅ | ✅ | **Verified** (`sales?quick_sale=1` accessible from dashboard). |
| **View / Print Invoices** | ❌ | ✅ | ✅ | **Verified** (`invoices` listed in navigation). |
| **Customer Directory** | ❌ | ✅ *(View / Add)* | ✅ *(Full CRM)* | **Verified** (`customers`, auto-adds on warrant issue). |
| **Google Contacts Sync** | ❌ | ❌ | ✅ | **Inferred** (Administrative capability). |
| **Customer Reviews Feed** | ❌ | ⚠️ *(View Only)* | ✅ | **Inferred** (`reviews` module in sidebar). |
| **Manage Stores / Branches** | ❌ | ❌ | ✅ | **Verified** (`stores` module is Business Owner exclusive). |
| **Manage Cashiers** | ❌ | ❌ | ✅ | **Verified** (`cashiers` module is Business Owner exclusive). |
| **Send Bulk SMS Campaigns** | ❌ | ❌ | ✅ | **Verified** (`sms` composer requires SMS credits purchase). |
| **Request Custom Sender ID** | ❌ | ❌ | ✅ | **Verified** (`sender-id` requires business registration proof). |
| **View SMS Logs** | ❌ | ⚠️ *(Store Scoped)* | ✅ *(All)* | **Verified** (`sms-logs` in navigation). |
| **Configure WhatsApp API** | ❌ | ❌ | ✅ | **Verified** (`whatsapp` integration settings). |
| **Buy Warrant & SMS Credits** | ❌ | ❌ | ✅ | **Verified** (`credits`, `subscriptions` are financial actions). |
| **View Financial Reports** | ❌ | ❌ | ✅ | **Verified** (`reports` shows sensitive business revenue). |
| **Configure Business Profile**| ❌ | ❌ | ✅ | **Verified** (`profile` manages TIN, logo, legal address). |
| **Edit Warranty Terms** | ❌ | ❌ | ✅ | **Verified** (`terms` defines legally binding merchant policies). |

---

## 4. Multi-Store Branch Scoping Logic

Client-side JavaScript (`app.js`, lines 164–263) provides concrete evidence of how store scoping is handled:

```javascript
// Excerpt from extracted production app.js
storeScopeLabel() {
    const context = this.storeContext();
    const scope = context.scope;
    if (!context.store_count) return '';
    if (scope === null || scope === undefined || scope === '' || scope === 'all') {
        return context.role === 'cashier' 
            ? (context.cashier_label_all || 'All my stores') 
            : 'All stores';
    }
    const store = (context.stores || []).find(item => String(item.id) === String(scope));
    return store ? String(store.name || 'Selected store') : 'Selected store';
}
```

### Architectural Rules Observed:
1. **Single-Store Cashier:** If a Cashier is assigned to exactly one branch (`stores.length === 1`), the branch selector is **disabled and locked**. All transactions default automatically to that store ID.
2. **Multi-Store Cashier:** If a Cashier is assigned to multiple branches, the selector provides an "All my stores" filter or allows toggling between permitted branch IDs.
3. **Business Owner:** Always has full multi-store visibility with an "All stores" global option and the ability to switch between branches on the fly.
4. **Scope Persistence:** On web, changing store scope triggers `POST /api/context/active-store { scope }` followed by page reload. In Flutter, this will update Riverpod's `activeStoreProvider` dynamically without app reloads.

---

## 5. Mobile Navigation & Guard Implementation

In the Flutter application, role-based navigation will be enforced at two levels:

1. **Routing Guards (`GoRouter`):**
   - Routes flagged as `role: business_owner` (such as `/billing`, `/reports`, `/settings`, `/cashiers`, `/stores`) will redirect Cashiers to `/dashboard` with an unauthorized banner.
2. **UI Component Filtering:**
   - The bottom navigation bar and drawer menu will conditionally render navigation items based on `currentUser.role`.
   - Action buttons like "Buy Credits" or "Add Branch" will be hidden from Cashier views.
