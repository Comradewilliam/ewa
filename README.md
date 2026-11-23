# eWarrant Native Android Application (Flutter)

Welcome to the official repository for the **eWarrant** native Android mobile application.

The application brings the existing hosted eWarrant platform ([ewarrant.co.tz](https://ewarrant.co.tz/)) into a high-performance native Flutter Android experience designed for Tanzanian merchants, retail electronics businesses, solar distributors, and their cashiers.

## 📌 Project Overview

- **Platform Target:** Android (SDK 21+ / Android 5.0 to Android 15+)
- **Framework:** Flutter (Dart 3.x)
- **Backend Architecture:** Integrates directly with the external production eWarrant REST API and database
- **Target Users:** 
  1. **Business Owners** (full business oversight, credits/subscriptions, reporting, staff management, store management)
  2. **Cashiers / Branch Staff** (store-scoped warranty issuance, quick sales, customer registration, stock viewing)
  3. **Public Consumers / Verification Agents** (unauthenticated QR warranty certificate verification)

---

## 📁 Repository Structure

```text
ewa/
├── .gitignore                          # Standard Flutter + discovery repository ignore rules
├── README.md                           # Project root documentation and overview
├── docs/                               # Engineering discovery & architecture documentation
│   ├── architecture/
│   │   └── flutter-architecture-proposal.md   # Architectural design proposal (Riverpod, Dio, GoRouter)
│   └── discovery/
│       ├── evidence-register.md               # Catalog of authentic production assets vs prototype clues
│       ├── screen-inventory.md                # 35-screen visual catalog mapped to production routes
│       ├── business-module-inventory.md       # Complete inventory of 14 core business modules
│       ├── network-analysis.md                # In-depth analysis of authentic HAR network captures
│       ├── authentication-assessment.md       # Login, registration, token, and session lifecycle
│       ├── roles-and-permissions.md           # Business Owner vs Cashier role matrix
│       ├── integrations-inventory.md          # SMS, WhatsApp Cloud API, Payment Gateways, Google APIs
│       ├── open-questions.md                  # Prioritized technical inquiries for the engineering lead
│       ├── risk-register.md                   # Technical, architectural, operational, and security risks
│       └── testing-checklist.md               # Manual testing checklist for authorized test accounts
```

---

## 🔒 Confidentiality & Repository Guidelines

1. **Private Repository:** This repository (`Comradewilliam/ewa`) is strictly private. Do not publish or expose proprietary endpoints, internal logic, or PII.
2. **Reference Materials Policy:** Authentic production captures (HAR files, desktop screenshots, dumps) and prototype archives must remain in local read-only reference storage and must **never** be committed or pushed to GitHub.
3. **Branching Strategy:**
   - `main`: Production-ready releases and approved architectural baselines.
   - `discovery/technical-discovery`: Documentation, discovery artifacts, and API contracts.
   - `feature/*`: Modular implementation branches (authorized upon discovery completion).

---

## 🚦 Current Project Status: Discovery Phase (Task 001)

The technical discovery phase is complete. Application implementation will proceed following official engineering lead authorization and client API specification alignment.
