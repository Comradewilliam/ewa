# Technical Risk Register & Mitigation Strategy

## 1. Document Scope

This document identifies potential technical, architectural, operational, security, and integration risks associated with the eWarrant Flutter mobile application project, scoring each risk by Likelihood and Impact and detailing proactive mitigations.

---

## 2. Risk Evaluation Matrix

```text
     Impact
       ▲
High   │  [R01] [R02]        [R04]
Med    │  [R03]       [R05]  [R06]
Low    │         [R07]
       └─────────────────────────► Likelihood
         Low     Med    High
```

| Risk ID | Risk Domain | Risk Description | Likelihood | Impact | Severity Score | Proactive Mitigation Strategy |
| :--- | :--- | :--- | :---: | :---: | :---: | :--- |
| **R01** | **Backend / Auth** | **Stateful Web Auth Dependency:** Backend only supports PHP session cookies (`PHPSESSID`) and CSRF tokens instead of mobile Bearer JWTs. | Medium | High | **High** | Request client backend team to expose a token-based authentication endpoint (`/api/v1/auth/token`). If legacy session is initially mandated, implement a dedicated Dio CookieJar interceptor while advocating for standard token auth. |
| **R02** | **Integration** | **Undocumented Production REST APIs:** Mobile development builds against inferred or prototype routes, causing breaking payload mismatches upon live integration. | High | High | **Critical** | Enforce clear discovery boundary. Keep architecture provisional. Request official OpenAPI / Postman specifications before writing production feature repositories. |
| **R03** | **Network** | **Intermittent Connectivity in East Africa:** Low-bandwidth or dropping cellular connections (2G/3G) cause failed warranty dispatches or lost sales records. | High | Medium | **High** | Implement Dio retry interceptors with exponential backoff; cache read-only catalogs locally (Hive / SQLite); show clean, contextual error states with retry buttons. |
| **R04** | **Financial** | **Zero-Credits Operational Deadlock:** Merchants running out of credits cannot issue warranties at point-of-sale, stalling customer checkout queues. | High | High | **Critical** | Implement prominent low-credit warning banners (e.g. at < 5 credits); provide one-tap mobile money top-up with instant STK Push confirmation. |
| **R05** | **Hardware** | **Camera Barcode / IMEI Scanning Incompatibility:** Low-cost Android devices with poor cameras struggle to scan dense 2D barcodes or reflective phone IMEI labels. | Medium | Medium | **Medium** | Utilize Google ML Kit via `mobile_scanner` with flashlight toggle, optical zoom controls, and always provide instant manual text fallback. |
| **R06** | **Messaging** | **Telco Sender ID & Delivery Failures:** Tanzanian telco regulations (TCRA) delay or reject custom alphanumeric Sender IDs, or carrier spam filters block warranty SMS. | Medium | Medium | **Medium** | Ensure the backend handles carrier delivery receipts; display message status (`sent`, `failed`) accurately in the app; emphasize WhatsApp notifications as a reliable alternative. |
| **R07** | **Security** | **Credential Compromise on Shared Devices:** Retail counter devices shared among multiple cashiers expose business financials or allow unauthorized credit purchases. | Medium | High | **High** | Strict role-based navigation guards; biometric unlock on app resume; store tokens in hardware keystore (`flutter_secure_storage`); auto-lock cashier sessions after inactivity. |
