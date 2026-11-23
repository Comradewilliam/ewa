# Third-Party Integrations & External Services Inventory

## 1. Document Scope

This document details all external third-party services, APIs, gateways, and hardware integrations identified across the eWarrant reference assets.

---

## 2. Integrations Inventory

| Service / Gateway | Category | Integration Purpose | Observed Evidence | Mobile Adaptation Strategy |
| :--- | :--- | :--- | :--- | :--- |
| **Tanzanian SMS Gateway** (Beem / NextSMS or similar) | Telecommunications | Automated SMS dispatch for new warranty links, expiry notices, and marketing broadcasts. | HAR 3 (`/api/sms/logs`), phone format `255XXXXXXXXX`, sender ID approval rules. | Handled server-side by eWarrant backend. Mobile app triggers dispatches via backend REST APIs. |
| **Meta WhatsApp Cloud API** | Messaging | Automated WhatsApp messaging delivering digital certificates and warranty documents. | `pages/business/whatsapp`, Screenshot 22, metadata description. | Handled server-side. Mobile app provides deep-linking to launch local WhatsApp client (`https://wa.me/`) for direct customer communication. |
| **Tanzanian Mobile Money Gateways** (M-Pesa, Tigo Pesa, Airtel Money, Halopesa) | Payments & Billing | Payment processing for Warrant Credits top-up and monthly subscription packages in Tanzanian Shillings (TZS). | `credits.php`, Screenshots 16, 17, 18, pricing in TZS. | Integrate backend STK Push / USSD Push for seamless in-app payment authorization directly on user's phone. |
| **Google Contacts API** | CRM / Address Book | Bulk import of merchant address book contacts into eWarrant customer directory. | Screenshots 26, 27 (`/pages/business/google-contacts`). | Implement native Android contact picker using `flutter_contacts` / `contacts_service` (permission `READ_CONTACTS`) as a faster, more reliable alternative to web OAuth. |
| **Camera Hardware Scanner** | Device Hardware | Optical barcode and QR code scanning for physical serial numbers, IMEI tags, and warranty certificates. | `create-warrant.php` (`html5-qrcode`), Screenshot 32. | Use `mobile_scanner` (Google ML Kit Barcode Scanning) on Android for sub-100ms hardware camera recognition. |
| **Thermal Receipt Printers** | Hardware Peripheral | 58mm / 80mm ESC/POS Bluetooth receipt printing for point-of-sale transactions. | Screenshot 31 (Invoices & Receipts). | Support Bluetooth ESC/POS printing via `esc_pos_utils` / `blue_thermal_printer` for retail counters. |
| **Google Tag Manager / Analytics** | Product Analytics | Web visitor analytics and conversion tracking. | HAR 1, 2, 3 (Measurement ID `G-H25DBNPDBY`). | Implement Firebase Analytics / Google Analytics for mobile app event tracking. |
| **Google Fonts (Barlow)** | Typography & UI | Brand font family across all headings and interfaces. | Extracted CSS, HAR font downloads (`barlow.woff2`). | Bundle official TrueType/OpenType `Barlow` font assets locally in the Flutter `assets/fonts/` directory. |
| **QR Code Generation** | Cryptography / Imaging | Dynamic generation of scannable QR verification matrices. | `verify.php`, `qr.png`, `api.qrserver.com`. | Generate QR codes entirely client-side using `qr_flutter` (zero network dependency and instantaneous rendering). |
| **PDF Generation Engine** | Document Rendering | Digital warranty certificate and invoice receipt PDF generation. | `warranty_10860_20261111.pdf`, Screenshot 31. | Support viewing via `flutter_pdfview` and client-side rendering via `pdf` package or streaming backend PDF bytes. |

---

## 3. Critical Integration Boundaries

1. **Server-Side Owned Integrations:**
   - SMS Gateway routing, message queueing, and telco carrier compliance.
   - WhatsApp Cloud API webhook listeners and token renewals.
   - Mobile Money payment webhooks (callback listener updating merchant credit balances).
2. **Client-Side Owned Integrations (Mobile App):**
   - Device camera capture for QR & Barcode decoding (Google ML Kit).
   - Local device contact book access (`READ_CONTACTS`).
   - Bluetooth peripheral discovery and thermal printer communication.
   - Secure token storage in Android hardware keystore.
   - Local document sharing via Android Intent share sheets.
