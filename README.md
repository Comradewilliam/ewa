# eWarrant Native Android Application (Flutter)

Welcome to the official repository for the **eWarrant** native Android mobile application.

The application connects to the existing eWarrant platform ([ewarrant.co.tz](https://ewarrant.co.tz/)), reusing the existing production backend and shared database to provide a dedicated Android application for retail merchants, electronics distributors, and staff.

---

## 📌 Project Context & Confirmed Decisions

- **Application Type:** Native Android application built with Flutter (Dart 3.x).
- **Authenticated Application Users:**
  1. **Business Owners:** Have full administrative access across all business modules, stores, staff, billing, and settings.
  2. **Cashiers / Employees:** Optional staff role with assigned permissions scoped to specific store branches.
- **Backend & Database:** Reuses the existing eWarrant backend and shared database. Existing website merchant and cashier accounts will log in directly.
- **Internet Requirement:** Mandatory internet connectivity at all times. No offline database synchronization is supported or required.
- **Business Scope:** All relevant existing website business functionalities are intended to be supported in the mobile application.
- **Customer Access:** No separate customer login application is required.
- **Public Warranty Verification:** Public digital warranty verification remains an unauthenticated public web/mobile service, not an authenticated application user role.

---

## 📁 Repository Structure

```text
ewa/
├── .gitignore                          # Flutter repository ignore rules (retaining Gradle wrappers)
├── README.md                           # Project root documentation and confirmed decisions
├── docs/                               # Engineering discovery & architecture documentation
│   ├── architecture/
│   │   └── flutter-architecture-proposal.md   # Proposed Flutter architecture (provisional)
│   └── discovery/
│       ├── evidence-register.md               # Strict 6-tier classification of project evidence
│       ├── screen-inventory.md                # 35-screen visual catalog mapped to production routes
│       ├── business-module-inventory.md       # Inventory of 14 core business modules
│       ├── network-analysis.md                # HAR network capture analysis (verified vs unverified)
│       ├── authentication-assessment.md       # Web auth review & open mobile contract questions
│       ├── roles-and-permissions.md           # Business Owner vs Cashier permissions matrix
│       ├── integrations-inventory.md          # Existing web integrations vs mobile considerations
│       ├── open-questions.md                  # Prioritized technical inquiries for backend lead
│       ├── risk-register.md                   # Technical, operational, and network connectivity risks
│       └── testing-checklist.md               # Authorized testing checklist for test merchant account
```

---

## 🔒 Confidentiality & Hygiene Guidelines

1. **Private Repository:** This repository (`Comradewilliam/ewa`) is private. All personal data, customer records, phone numbers, and credentials must be redacted.
2. **Reference Materials Policy:** Authentic production captures (HAR files, desktop screenshots) and reference archives must remain in local read-only reference storage and must **never** be committed or pushed to GitHub.
3. **Branching Strategy:**
   - `main`: Release baseline.
   - `discovery/technical-discovery`: Discovery documentation and API contract reviews.
   - `feature/*`: Modular implementation branches (authorized only after engineering review).

---

## 🚦 Project Status: Discovery Review (Task 001.1)

Technical discovery documentation has been reviewed and corrected to align with strict evidence classification standards. Application implementation will begin only after official authorization and receipt of the production API documentation.
