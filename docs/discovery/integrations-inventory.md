# Third-Party Integrations & External Services Inventory

## 1. Document Scope

This document catalogs existing external integrations observed on the hosted eWarrant website and records proposed mobile integrations for client review.

A strict distinction is maintained between:
- **Existing Website Integrations:** Confirmed via network captures, screenshots, or extracted frontend code.
- **Proposed Mobile Considerations:** Concepts submitted for client confirmation, not currently part of the approved initial scope.

---

## 2. Existing Website Integrations (Observed)

| Service / Integration | Observed Role on Website | Evidence Source | Classification |
| :--- | :--- | :--- | :--- |
| **SMS Gateway (Provider Unconfirmed)** | Dispatches automated warranty notification links and bulk SMS messages to Tanzanian numbers (`255XXXXXXXXX`). Specific provider is unconfirmed. | HAR 3 (`/api/sms/logs`), Screenshot 1 | **HAR Confirmed** (Activity confirmed; specific provider unknown). |
| **Meta WhatsApp Cloud API** | Delivers automated digital warranty certificate links via WhatsApp messaging. | Screenshot 22 (`/pages/business/whatsapp`) | **Visually Observed** |
| **Mobile Money & Card Payments (Gateway Unconfirmed)** | Processes credit package top-ups in Tanzanian Shillings (TZS). Specific aggregator/gateway is unconfirmed. | Screenshots 16, 17, 18, `credits.php` | **Visually Observed** (Payment UI observed; gateway backend contract unknown). |
| **Google Contacts API (Web OAuth)** | Allows merchants to connect a Google Account to import contact lists into their eWarrant customer directory. | Screenshots 26, 27 (`/pages/business/google-contacts`) | **Visually Observed** |
| **Google Tag Manager / Analytics** | Web user analytics tracking. | HAR 1, 2, 3 (Measurement ID `G-H25DBNPDBY`) | **HAR Confirmed** |
| **Google Fonts (Barlow)** | Brand font typography across all screens. | Extracted CSS, HAR font downloads | **HAR Confirmed** |
| **QR Code Verification Generation** | Dynamic generation of scannable QR verification matrices. | `verify.php`, `qr.png` | **Extracted Frontend Reference** |
| **PDF Certificate Generation** | Generation of downloadable warranty certificate and invoice documents. | Screenshot 31, PDF artifact | **Visually Observed** |

---

## 3. Proposed Mobile-Specific Considerations (Pending Review)

The following capabilities are technical suggestions for mobile execution and **are not approved initial requirements**:

| Proposed Capability | Proposed Mobile Purpose | Current Status | Client Decision Required |
| :--- | :--- | :--- | :--- |
| **Hardware Camera Scanner (`mobile_scanner`)** | Scan physical serial numbers, IMEI tags, and warranty QR codes using device camera. | **Proposed Initial Addition** | Confirm camera scanner is desired for counter efficiency. |
| **Native Device Contact Picker** | Import contacts directly from the device's local phonebook (`READ_CONTACTS`) as an alternative or complement to Google Contacts web OAuth. | **Optional Idea (Post-MVP)** | Client confirmation needed whether cloud Google Contacts or native contacts is preferred. |
| **Bluetooth Thermal Receipt Printing** | Direct ESC/POS printing for physical 58mm/80mm counter receipts. | **Optional Future Enhancement** | Not part of approved initial scope. To be evaluated if requested. |
| **Biometric Authentication (`local_auth`)** | Fingerprint / Face Unlock for session resumption. | **Optional Future Enhancement** | Not part of approved initial scope. |
| **Firebase Cloud Messaging (FCM)** | Push notifications replacing background polling. | **Optional Future Enhancement** | To be evaluated after core REST API integration is established. |

---

## 4. Unknown Integration Contracts for Client Confirmation

1. **SMS Gateway API Contract:** What triggers SMS dispatch on warrant creation (automatic backend event or client API call)?
2. **Mobile Money Payment Gateway Contract:** What is the technical mechanism for mobile credit top-up (backend STK Push vs in-app webview checkout)?
3. **Google Contacts Sync Backend:** Is the Google Contacts OAuth flow handled entirely server-side, or does the mobile app interact with Google APIs directly?
