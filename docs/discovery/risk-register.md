# Technical Risk Register & Mitigation Strategy

## 1. Document Scope

This document identifies technical, operational, and integration risks for the eWarrant Flutter mobile application project, scoring each risk by Likelihood and Impact and detailing proactive mitigations.

---

## 2. Risk Evaluation Matrix

```text
     Impact
       ▲
High   │  [R01] [R02]        [R04]
Med    │  [R03]       [R05]  [R06]
Low    │
       └─────────────────────────► Likelihood
         Low     Med    High
```

| Risk ID | Risk Domain | Risk Description | Likelihood | Impact | Severity Score | Proactive Mitigation Strategy |
| :--- | :--- | :--- | :---: | :---: | :---: | :--- |
| **R01** | **Backend / Auth** | **Stateful Web Auth Dependency:** Backend only supports PHP session cookies (`PHPSESSID`) and CSRF tokens instead of mobile Bearer JWTs. | Medium | High | **High** | Request client backend team to expose a stateless token-based endpoint. If temporary session cookies must be used, implement a dedicated Dio CookieJar while advocating for standard token auth. |
| **R02** | **Integration** | **Undocumented Production REST APIs:** Building against inferred routes or prototype PHP files creates breaking payload mismatches upon live integration. | High | High | **Critical** | Halt implementation until official REST API documentation or Swagger/Postman contracts are provided. Build provisional data models with strong deserialization error handling. |
| **R03** | **Network** | **Mandatory Internet & Flaky Cellular Connectivity:** Dropping 2G/3G connections in retail shops cause timeouts or duplicate warrant/sale submissions. | High | High | **Critical** | Implement network connectivity banners, request debouncing, disable submit buttons during in-flight requests, and apply safe retry policies on idempotent GET requests. |
| **R04** | **Financial** | **Zero-Credits Operational Deadlock:** Merchants running out of credits cannot issue warranties at checkout, stalling customer sales queues. | High | High | **Critical** | Display prominent low-credit warning badges when balance is low (< 5 credits); provide rapid in-app credit top-up workflows. |
| **R05** | **Hardware** | **Camera Barcode / IMEI Scanning Variance:** Low-cost Android devices with poor camera focus struggle to scan dense serial/IMEI barcodes or reflective phone tags. | Medium | Medium | **Medium** | Utilize Google ML Kit via `mobile_scanner` with flashlight toggle, optical zoom controls, and provide immediate manual text input fallback. |
| **R06** | **Messaging** | **SMS Carrier Delivery Failures:** Telco network delays or spam filtering cause customers not to receive warranty SMS links immediately. | Medium | Medium | **Medium** | Display delivery status (`sent`, `failed`) from SMS logs; provide instant digital receipt sharing via WhatsApp/PDF as a direct counter fallback. |
