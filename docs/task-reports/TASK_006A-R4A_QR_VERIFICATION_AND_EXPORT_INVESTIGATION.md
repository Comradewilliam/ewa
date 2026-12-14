# TASK 006A-R4A — EXISTING QR VERIFICATION AND WARRANTY EXPORT INVESTIGATION

- **Project:** eWarrant Native Android Application (`ewarrant_mobile`)
- **Repository:** `Comradewilliam/ewa`
- **Branch:** `feature/flutter-foundation`
- **Investigation Date:** `2026-12-14`
- **Reference Directory Inspected:** `../ewa-reference`
- **Live Public URLs Checked (Read-Only):** `https://ewarrant.co.tz/8556c3f4`, `https://ewarrant.co.tz/verify?id=<UUID>`, `https://ewarrant.co.tz/.well-known/assetlinks.json`
- **Safety Posture:** Strictly read-only forensic investigation. Zero application code, reference files, API docs, or database records were modified; zero production write requests were executed; zero credentials, tokens, or customer personal information are exposed.

---

## 1. Executive Summary

This forensic investigation examined how the existing eWarrant website handles QR-code generation, short-URL resolution (`https://ewarrant.co.tz/{8-char-hex}`), public verification (`/verify?id=<UUID>`), and warranty PDF/PNG export, and cross-checked all findings against the official OpenAPI v1 specification (`ewarrant-openapi.yaml`).

### Core Findings
1. **Critical Distinction About `../ewa-reference` (`CONFIRMED`):** The sibling `../ewa-reference` directory is **not** the live production PHP backend source repository. Per `../ewa-reference/README.md:1-43`, it is a Website Extractor static clone (`2026-11-11`) paired with a simplified local PHP/SQLite replica (`router.php`, `.htaccess`, `verify.php`, `api/warrants/create.php`). Live production (`https://ewarrant.co.tz`) diverges meaningfully from that local replica.
2. **QR Short URL Resolution (`CONFIRMED`):** On live production, `GET https://ewarrant.co.tz/8556c3f4` returns **`HTTP 301 Moved Permanently`** with `Location: /verify?id=<UUID>` (`Server: LiteSpeed`, `Cache-Control: no-store, no-cache, must-revalidate`). The 8-character hex short code resolves server-side to a canonical 36-character UUID (matching `WebSessionRequest.resource` `format: uuid` in `ewarrant-openapi.yaml:685-688`).
3. **Public Verification Page (`CONFIRMED`):** `https://ewarrant.co.tz/verify?id=<UUID>` is **unauthenticated** and **strictly HTML** (`Content-Type: text/html; charset=UTF-8`, even when `Accept: application/json` is sent). Both the 1D serial/IMEI barcode and the QR code on the live page are **server-generated inline base64 PNGs** (`data:image/png;base64,...`), not third-party `api.qrserver.com` links. Invalid UUIDs return `HTTP 200 OK` HTML (`Verify Warranty - e-Warrant`), not a JSON `404`.
4. **PDF Generation Engine & Storage (`CONFIRMED` engine / `INFERRED` on-demand / `UNKNOWN` temp-file retention):** Binary metadata inspection of the real production sample `../ewa-reference/warranty_10860_20261111.pdf` proves it was generated **on the PHP server using `dompdf 2.0.8 + CPDF`** (`%PDF-1.7`, `/CreationDate: D:20261111120403+03'00'`). Comparing its creation timestamp (`12:04:03`) against the HAR 3 SMS delivery timestamp for the same certificate (`12:03:11`, `docs/discovery/network-analysis.md:75`) shows the PDF was generated **52 seconds after** warrant issuance — strongly indicating **on-demand PHP server generation** rather than permanent pre-generation at creation time. Whether production streams directly or caches transiently on disk is `UNKNOWN` because the production PHP export controller is not present in `../ewa-reference`.
5. **PNG Export (`UNKNOWN`):** No PNG export source code (`html2canvas`, `dom-to-image`, GD/Imagick, or export route) exists in `../ewa-reference`, and **zero** PDF/PNG download buttons exist on the public `/verify?id=<UUID>` HTML page. PNG export is an authenticated web-dashboard feature whose exact mechanism requires backend confirmation.
6. **Native API & App Links Readiness (`CONFIRMED`):** Native in-app QR verification, warrant detail retrieval, and PDF/PNG download are **not supported** by `eWarrant Mobile API v1.0.0`. Additionally, `https://ewarrant.co.tz/.well-known/assetlinks.json` currently returns **`404 Not Found`**, blocking verified Android App Links until configured alongside a finalized Android `applicationId`.

---

## 2. Scope and Methodology

### Phase 1 Baseline (`CONFIRMED`)
- **Repository Root:** `C:/Users/hp/Documents/ewarranty-project/ewa`
- **Active Branch:** `feature/flutter-foundation`
- **Pre-Existing Working Tree State (Preserved Untouched):**
  - `M .gitignore` (unstaged user modification)
  - `?? devtools_options.yaml` (untracked file)
- **Reference Directory:** `C:/Users/hp/Documents/ewarranty-project/ewa-reference`

### Evidence Sources Examined
1. **Local Reference Files (`../ewa-reference/`):** `README.md`, `.htaccess`, `router.php`, `verify.php`, `config/database.php` (DDL only), `api/warrants/create.php`, `api/warrants/list.php`, `pages/business/warrants.php`, `pages/business/create-warrant.php`, `js/app.js`, `assets/js/app.js`, `index.html`, `warranty_10860_20261111.pdf` (raw binary PDF metadata), and `ewarrant-openapi.yaml`.
2. **Safe Read-Only Live Public HTTP Checks:**
   - `GET https://ewarrant.co.tz/8556c3f4` (redirects disabled to inspect exact status & `Location` header).
   - `GET https://ewarrant.co.tz/verify?id=<UUID>` (with `Accept: application/json` to test content negotiation and inspect DOM structure, `<script>` tags, `<img>` sources, and buttons — zero PII retained).
   - `GET https://ewarrant.co.tz/verify?id=00000000-0000-0000-0000-000000000000` (invalid UUID handling).
   - `GET https://ewarrant.co.tz/.well-known/assetlinks.json` (Android App Links readiness).
3. **Prior Repository Audit Documents:** `docs/task-reports/TASK_006A_FULL_PRODUCTION_API_AUDIT_REPORT.md`, `docs/discovery/network-analysis.md`, `docs/api-audit/har-to-official-api-comparison.md`, `reports/video-navigation-review/video-analysis.md`.

### Classification Standard
- **`CONFIRMED`** — Directly proven by inspected source code, PDF binary metadata, or observed live HTTP response.
- **`INFERRED`** — Strongly indicated by converging evidence, but not conclusively proven without live server PHP source.
- **`UNKNOWN`** — Insufficient evidence (production server PHP source file absent from `../ewa-reference`).

---

## 3. QR Generation and URL Resolution Findings

### A. QR URL Structure & Short Identifier
- **Short URL Format (`CONFIRMED`):** `https://ewarrant.co.tz/{8-char-hex}` (e.g., `https://ewarrant.co.tz/8556c3f4`), verified identically across:
  - Sample production PDF `../ewa-reference/warranty_10860_20261111.pdf` (embedded QR code and text link).
  - Production HAR 3 SMS delivery log (`docs/discovery/network-analysis.md:73`: `Link: https://ewarrant.co.tz/[REDACTED_HASH]`).
  - Local replica `../ewa-reference/api/warrants/create.php:40,86-87`.
- **What the Short Identifier Represents:**
  - In the **local replica** (`../ewa-reference/api/warrants/create.php:40`), `$hashCode = substr(md5(uniqid((string)mt_rand(), true)), 0, 8)` — a random 8-character lowercase hex string stored in `warrants.hash_code VARCHAR(32) UNIQUE NOT NULL` (`../ewa-reference/config/database.php:90`). (`CONFIRMED` for local replica.)
  - On **live production**, the 8-character hex code maps to a 36-character UUID returned in `Location: /verify?id=<UUID>` (`CONFIRMED`). Whether the production 8-char code is a random hex short token stored in a dedicated column/short-links table or a deterministic prefix/hash of the UUID is **`UNKNOWN`** (production PHP source not in `../ewa-reference`).
- **How the Short URL Resolves to `/verify?id=<UUID>`:**
  - **Live Production (`CONFIRMED`):** `GET https://ewarrant.co.tz/8556c3f4` returns **`HTTP 301 Moved Permanently`** with header `Location: /verify?id=<UUID>`, `Content-Type: text/html; charset=UTF-8`, `Cache-Control: no-store, no-cache, must-revalidate`, `Server: LiteSpeed`.
  - **Mechanism (`INFERRED`):** Because an `.htaccess` regex alone cannot compute an arbitrary database UUID from an 8-character short code, LiteSpeed/Apache rewrites `/{8-char-hex}` to a PHP front-controller/resolver script, which looks up the warrant's UUID in the production database and emits the `301 Moved Permanently` redirect to `/verify?id=<UUID>`.
  - **Local Replica Divergence (`CONFIRMED`):** `../ewa-reference/.htaccess:21` (`RewriteRule ^([a-fA-F0-9]{8})$ verify.php?code=$1 [L,QSA]`) and `../ewa-reference/router.php:32-36` internally route directly to `verify.php` without issuing a `301` redirect and without a `uuid` column in `../ewa-reference/config/database.php:87-108`.

### B. QR Image Generation
- **Live Production (`CONFIRMED`):** The live `/verify?id=<UUID>` HTML embeds the QR code as an **inline base64 PNG data URI** (`<img src="data:image/png;base64,...">`, length `1,654` chars) alongside an inline base64 PNG 1D barcode (`length 322` chars). There are **zero** references to `api.qrserver.com` on live production.
- **Local Replica Divergence (`CONFIRMED`):** `../ewa-reference/verify.php:77` uses external `https://api.qrserver.com/v1/create-qr-code/?size=150x150&data=...` and omits the 1D barcode.
- **Scanner Library Observed in Web JS (`CONFIRMED`):** `../ewa-reference/js/app.js:887-1087` and `../ewa-reference/pages/business/create-warrant.php:21,151-168` load `html5-qrcode@2.3.8` solely for **scanning IMEI/serial barcodes during warrant creation**, not for QR verification.

---

## 4. Public Verification Flow

| Aspect | Finding | Classification | Evidence |
|---|---|---|---|
| **Entry Route** | `GET /verify?id=<UUID>` (reached via `301` from `/{8-char-hex}`) | `CONFIRMED` | Live HTTP `301` → `/verify?id=<UUID>` |
| **Authentication Required** | **No** — publicly accessible without session cookies or bearer token | `CONFIRMED` | Live unauthenticated `GET` returned `200 OK` (`16,489` bytes) |
| **Response Format / JSON Support** | **Strictly HTML** (`text/html; charset=UTF-8`). Sending `Accept: application/json` still returns HTML (`Starts with JSON?: False`). | `CONFIRMED` | Live `GET` with `Accept: application/json` |
| **Invalid / Non-Existent ID Behavior** | `GET /verify?id=00000000-0000-0000-0000-000000000000` returns **`HTTP 200 OK`** HTML (`<title>Verify Warranty - e-Warrant</title>`) rendering a not-found UI state (same pattern as `../ewa-reference/verify.php:64-74`). | `CONFIRMED` | Live `GET` with nil UUID; `../ewa-reference/verify.php:64-74` |
| **Database Query (Local Replica vs Live)** | Local replica `../ewa-reference/verify.php:15-18` queries `SELECT * FROM warrants WHERE hash_code = ? OR warrant_no = ? LIMIT 1`. Live production queries by UUID (`id=<UUID>`), likely joining business/store/terms/reviews tables. | Local: `CONFIRMED`<br>Live SQL: `INFERRED` | `../ewa-reference/verify.php:15-18`; live DOM sections |
| **Publicly Displayed Fields** | Brand logo, Business header, Status badge, Certificate No., `Product` (name & price), `Qty`, `Serial / IMEI No.` + 1D barcode PNG, `Customer`, `Phone`, `Region`, `Gender`, `Issue Date`, `Expiry Date`, `Status`, `Scan QR to Verify Warranty` + QR PNG, collapsible `View Terms & Conditions` button, and a customer review section (`review` appears 37 times in live HTML). | `CONFIRMED` | Live `/verify?id=<UUID>` DOM label & keyword audit |
| **Export Buttons on Public Page** | **None.** Zero `pdf`, `download`, `export`, or `print` buttons/scripts exist on live `/verify?id=<UUID>`. | `CONFIRMED` | Live `/verify?id=<UUID>` keyword audit (`pdf: 0`, `download: 0`, `export: 0`, `print: 0`) |
| **Reuse Without Duplicating Business Rules** | Cannot be consumed as a JSON API directly (HTML scraping is brittle and discouraged). The backend team can reuse its existing PHP database lookup/domain logic behind a new read-only `/api/v1` JSON endpoint. | `CONFIRMED` / `INFERRED` | Live HTML-only response + OpenAPI v1 audit |

---

## 5. PDF Generation and Storage Findings

### Direct Evidence-Based Answers to Phase 3 Questions

1. **Where is the PDF generated? (`CONFIRMED` — On the PHP server)**
   - Raw binary inspection of `../ewa-reference/warranty_10860_20261111.pdf` reveals:
     - Header: `%PDF-1.7`
     - `/Producer`: **`dompdf 2.0.8 + CPDF`**
     - `/CreationDate`: `D:20261111120403+03'00'`
     - `/ModDate`: `D:20261111120403+03'00'`
   - `Dompdf 2.0.8 + CPDF` is a **server-side PHP HTML-to-PDF library**. The PDF is **not** generated in the browser via `jsPDF`/`window.print()` and **not** via an external SaaS PDF API.

2. **Is the generated PDF permanently stored, generated on demand, or temporarily cached? (`INFERRED` on-demand / `UNKNOWN` disk caching)**
   - **Evidence for on-demand generation (`INFERRED`):**
     - HAR 3 (`docs/discovery/network-analysis.md:75`) recorded the SMS notification for warranty `#10860` at **`2026-11-11 12:03:11`**.
     - The PDF `warranty_10860_20261111.pdf` has `/CreationDate` = **`2026-11-11 12:04:03 +03:00`** — **52 seconds later**, consistent with the merchant viewing the certificate and triggering on-demand `Dompdf` rendering at download time.
     - Neither the local `warrants` schema (`../ewa-reference/config/database.php:87-108`) nor OpenAPI v1 (`ewarrant-openapi.yaml`) contains any `pdf_path`, `pdf_url`, or file-storage field.
   - **Limitation (`UNKNOWN`):** Because the production PHP export controller (e.g., `/pages/business/view-warrant` or its download handler) is not present in `../ewa-reference`, it cannot be conclusively proven whether production calls `$dompdf->stream(...)` purely in memory or writes a temporary file to disk with cleanup.

3. **Is there an actual PDF file URL? (`UNKNOWN` in web / `CONFIRMED` absent in OpenAPI v1)**
   - No static or signed PDF file URL is documented in `ewarrant-openapi.yaml` (`0` binary/PDF endpoints) or present in `../ewa-reference` PHP/JS source files.

4. **Is there an existing authenticated or public download route? (`CONFIRMED` absent publicly / `INFERRED` authenticated web-only)**
   - **Public route:** Confirmed absent on `https://ewarrant.co.tz/verify?id=<UUID>` (`pdf: 0`, `download: 0`).
   - **Authenticated web route:** Strongly inferred to exist behind the authenticated web dashboard (`/pages/business/view-warrant` or similar), supported by: (a) marketing copy in `../ewa-reference/index.html:130-132,380`, (b) `WebSessionRequest` `module: "view-warrant"` with `resource: "<uuid>"` in `ewarrant-openapi.yaml:684-688`, and (c) the cashier permission toggle `Export Warrants` observed in `reports/video-navigation-review/video-analysis.md:118`. Exact PHP route path is `UNKNOWN` (file absent from `../ewa-reference`).

5. **Does the PDF contain the same data as the verification page? (`CONFIRMED`)**
   - Yes, almost identical: Business Name & Phone, Status pill (`ACTIVE`), Certificate No., Product Name/Price/Qty, Serial/IMEI + 1D barcode, Customer Name/Phone/Region/Gender, Issue Date, Expiry Date, Period (`7 Days`), Terms link (`https://ewarrant.co.tz/{hash}`), and QR block. Minor difference: the public HTML page expands full Terms inline and adds a customer review section, while the PDF links to the verification URL for full terms.

6. **How is the QR code embedded in the PDF? (`CONFIRMED` / `INFERRED`)**
   - Visually confirmed in `../ewa-reference/warranty_10860_20261111.pdf` as a raster QR image encoding `https://ewarrant.co.tz/8556c3f4` inside a white card in the navy footer band. Given live `/verify?id=<UUID>` embeds a server-generated `data:image/png;base64,...` QR image and `Dompdf` renders HTML-to-PDF directly from `data:image/png;base64,...` `<img>` tags, it is strongly `INFERRED` that the same PHP QR generator feeds both `/verify` and the `Dompdf` template.

7. **What happens if the user exports an old warranty? (`INFERRED` / `UNKNOWN`)**
   - If `Dompdf` renders on demand from live database rows (`INFERRED`), exporting an old warranty re-renders using current database values (including updated status such as `EXPIRED`). Whether historical business branding/terms snapshots are preserved is `UNKNOWN` and requires backend confirmation.

8. **Can the existing generation logic be reused by Flutter, or is a new API contract required? (`CONFIRMED`)**
   - Flutter **cannot** call the legacy session-cookie web export route directly through `ApiClient` (which enforces Bearer auth and `/api/v1` prefix). Either (a) the backend must expose an authenticated `/api/v1/warrants/{id}/pdf` (`application/pdf`) endpoint reusing its existing `Dompdf 2.0.8` generator, OR (b) the backend must document a typed `GET /api/v1/warrants/{id}` JSON contract so Flutter can generate PDFs locally, OR (c) as a temporary fallback only, open `POST /api/v1/auth/web-session` (`module: "view-warrant"`, `resource: "<uuid>"`) in Chrome Custom Tabs.

---

## 6. PNG Generation Findings

- **Source-Code Evidence (`CONFIRMED` absent from `../ewa-reference` & public `/verify`):**
  - A full-text search across all `.php`, `.js`, and `.html` files in `../ewa-reference/` returned **zero** matches for `html2canvas`, `dom-to-image`, `toDataURL`, `toBlob`, `imagepng`, `Imagick`, or any PNG export handler.
  - The only references to PNG export in `../ewa-reference/` are landing-page marketing copy (`index.html:131-132`: *"PDF & PNG export — Download warranty cards as PDF or PNG"*; `index.html:380`: *"Export PDF or PNG when needed"*).
  - Live `https://ewarrant.co.tz/verify?id=<UUID>` contains **zero** PNG export buttons or canvas-capture libraries.
- **Conclusion (`UNKNOWN`):** PNG export exists only on an authenticated web page not captured in `../ewa-reference/` (most likely `/pages/business/view-warrant`). Whether it captures the rendered HTML card in the browser (e.g., `html2canvas`) or renders server-side (e.g., GD/Imagick/headless conversion of the `Dompdf` output) is **`UNKNOWN`** and must be confirmed by the backend team.

---

## 7. API Capability Comparison

Cross-checked against `../ewa-reference/ewarrant-openapi.yaml` (`v1.0.0`, OpenAPI `3.1.0`) and `docs/task-reports/TASK_006A_FULL_PRODUCTION_API_AUDIT_REPORT.md`:

| Capability | Existing website implementation | Documented API support (`/api/v1`) | Native app readiness | Evidence |
|---|---|---|---|---|
| **QR verification** | Public unauthenticated HTML page at `/verify?id=<UUID>` displaying full certificate, inline base64 barcode/QR, terms, and reviews (`CONFIRMED`). | **None.** Zero public or authenticated verification endpoints (`CONFIRMED`). | **Blocked for native JSON UI.** Can only open `https://ewarrant.co.tz/{hash}` in external browser / Custom Tab unless backend adds a JSON endpoint. | Live `GET /verify?id=<UUID>`; `ewarrant-openapi.yaml:45-400`; `TASK_006A_FULL_PRODUCTION_API_AUDIT_REPORT.md` §11 |
| **QR identifier resolution** | `GET /{8-char-hex}` returns `HTTP 301 Moved Permanently` → `Location: /verify?id=<UUID>` (`CONFIRMED`). | **None.** Zero endpoints accept an 8-char `hash_code` (`CONFIRMED`). | **Not natively supported.** App cannot resolve `{hash_code}` → `UUID` via `/api/v1`. | Live `GET /8556c3f4` (`301` header); `ewarrant-openapi.yaml:45-400` |
| **Warranty details** | Public HTML (`/verify?id=<UUID>`) + authenticated web module (`view-warrant` taking `uuid`) (`CONFIRMED`). | **Partial / Indirect Only.** `GET /warrants` returns untyped `ListData.items`; **no** `GET /warrants/{id}`; `POST /auth/web-session` supports `module: "view-warrant"` + `resource: "<uuid>"` (response untyped) (`CONFIRMED`). | **Blocked for native detail screen** until `GET /warrants` item fields are confirmed or `GET /warrants/{id}` is added. | `ewarrant-openapi.yaml:159-187, 639-645, 678-688` |
| **PDF export** | PHP server-side `dompdf 2.0.8 + CPDF` on authenticated web dashboard (`CONFIRMED` engine; `INFERRED` on-demand). Not on public `/verify`. | **None.** Zero `application/pdf` or binary endpoints (`CONFIRMED`). | **Blocked for native PDF download/share.** Requires `/api/v1/warrants/{id}/pdf` or confirmed JSON fields for local PDF generation. | `warranty_10860_20261111.pdf` `/Producer`; `ewarrant-openapi.yaml:45-400` |
| **PNG export** | Advertised on landing page (`index.html:131-132,380`); absent from public `/verify`; mechanism `UNKNOWN`. | **None.** Zero `image/png` or binary endpoints (`CONFIRMED`). | **Blocked for server PNG.** Flutter can alternatively render a native widget to PNG locally (`RepaintBoundary`) once typed warrant detail JSON is available. | `../ewa-reference/index.html:131-132,380`; live `/verify` audit; `ewarrant-openapi.yaml` |
| **PDF download URL** | Exact authenticated web route `UNKNOWN` (source absent from `../ewa-reference`). | **None.** No `pdf_url` field documented anywhere in OpenAPI v1 (`CONFIRMED`). | **Not available.** | `ewarrant-openapi.yaml:549-789` |

---

## 8. Native Flutter Integration Implications

1. **Opening Public Verification Today (Zero Backend Changes):** The Flutter app can scan a QR code encoding `https://ewarrant.co.tz/{8-char-hex}` (validated strictly against origin `https://ewarrant.co.tz` and `^[a-fA-F0-9]{8}$`) and open it in **Android Chrome Custom Tabs** or an external browser. It must **not** treat `/verify?id=<UUID>` as a JSON endpoint or scrape its HTML.
2. **Android App Links (`CONFIRMED` Not Ready Yet):**
   - `https://ewarrant.co.tz/.well-known/assetlinks.json` currently returns **`404 Not Found`**.
   - `ewa/android/app/build.gradle.kts` still uses provisional `com.example.ewarrant_mobile`.
   - Even after `assetlinks.json` is deployed, intercepting `https://ewarrant.co.tz/{8-char-hex}` inside Flutter only improves UX if the app has a **public `/api/v1` JSON verification endpoint** to render natively (otherwise intercepting the link just to reopen a browser creates a poor loop).
3. **Authenticated `view-warrant` Bridge (`POST /auth/web-session`):** OpenAPI v1 already declares `WebSessionRequest` with `module: "view-warrant"` and `resource: "<uuid>"` (`ewarrant-openapi.yaml:678-688`), which matches the UUID format observed in the live `301` redirect (`/verify?id=<UUID>`). However, its response JSON shape is untyped (`SuccessResponse`), and `GET /warrants` does not document whether each item includes `uuid`.
4. **Native PDF/PNG Share (`share_plus` / `FileProvider`):** Requires either:
   - **Option A (Best Parity):** Backend exposes `GET /api/v1/warrants/{id}/pdf` (`bearerAuth`, `application/pdf`) reusing its existing `Dompdf 2.0.8` renderer, so Android downloads the exact canonical PDF and shares it via Android `Share` sheet.
   - **Option B (Local Rendering):** Backend exposes typed `GET /api/v1/warrants/{id}` (plus merchant `logo_url`), and Flutter generates PDF (`pdf` package) and PNG (`RepaintBoundary`) locally on device.

---

## 9. Confirmed Facts Versus Unresolved Questions

### Confirmed Facts (`CONFIRMED`)
- `../ewa-reference` is a static Website Extractor clone + local PHP/SQLite replica, not the live production backend source.
- Live `https://ewarrant.co.tz/8556c3f4` returns `HTTP 301 Moved Permanently` → `Location: /verify?id=<UUID>`.
- Live `https://ewarrant.co.tz/verify?id=<UUID>` is public (unauthenticated), strictly HTML (`text/html; charset=UTF-8`, ignores `Accept: application/json`), embeds server-generated inline base64 PNGs for both the 1D barcode and QR code, and contains zero PDF/PNG export buttons.
- Live invalid UUID returns `HTTP 200 OK` HTML (`Verify Warranty - e-Warrant`).
- Live `https://ewarrant.co.tz/.well-known/assetlinks.json` returns `HTTP 404 Not Found`.
- Production sample `warranty_10860_20261111.pdf` was generated server-side by PHP **`dompdf 2.0.8 + CPDF`** (`%PDF-1.7`, `CreationDate: 2026-11-11 12:04:03 +03:00`).
- `ewarrant-openapi.yaml` (`v1.0.0`) has zero QR verification, hash-resolution, single-warrant detail, PDF, or PNG endpoints.

### Unresolved Questions (`INFERRED` / `UNKNOWN`)
- Whether production `Dompdf 2.0.8` streams PDFs purely in memory on demand or caches temporary PDF files on disk (`INFERRED` on-demand; disk persistence `UNKNOWN`).
- How production generates **PNG** exports on the authenticated `view-warrant` page (browser `html2canvas` vs. server-side GD/Imagick) (`UNKNOWN`).
- Exact production database schema linking the 8-char `hash_code` to the 36-char `uuid` (`UNKNOWN`).
- Exact authenticated web route(s) for PDF/PNG export (`UNKNOWN`).
- Whether `GET /api/v1/warrants` items include `uuid`, `hash_code`, `verify_url`, and full certificate fields (`UNKNOWN`).

---

## 10. Recommendations and Required Client/Backend Clarifications

### Questions for the Backend / Client Team
1. **Public Verification API:** Can you add a public read-only endpoint `GET /api/v1/public/warrants/{code}` (accepting either the 8-char `hash_code` or `uuid`) returning JSON certificate fields (`status`, `warrant_no`, `business`, `product`, `serial_number`, `customer`, `issue_date`, `expiry_date`, `period_days`, `terms_html`, `verify_url`), or should the app open `https://ewarrant.co.tz/{hash_code}` in Chrome Custom Tabs?
2. **PDF Download API:** Since the PHP server already renders canonical PDFs with `Dompdf 2.0.8`, can you expose `GET /api/v1/warrants/{uuid}/pdf` (`bearerAuth`, `Content-Type: application/pdf`) reusing the existing `Dompdf` renderer?
3. **Warrant Detail & List Schema:** Can you confirm the exact JSON fields returned by `GET /api/v1/warrants` (specifically `uuid`, `hash_code`, `verify_url`, `terms_html`, `business_logo_url`) and whether `GET /api/v1/warrants/{uuid}` will be added?
4. **PNG Export Expectation:** How does the web dashboard currently generate PNG exports, and for native Android is local `RepaintBoundary` PNG export acceptable once warrant detail JSON is available?
5. **Android App Links:** Confirm the final production Android `applicationId` and deployment of `https://ewarrant.co.tz/.well-known/assetlinks.json`.

### Recommended Next Step
Do **not** implement native QR verification or PDF download against undocumented/guessed routes. Proceed with read-only **`GET /dashboard`**, **`GET /credits/balances`**, and **`GET /warrants`** integration (which is already documented in OpenAPI v1 and safe on production) while awaiting backend confirmation on the 5 items above.

---

## 11. Exact Source File Paths and Line References

- `../ewa-reference/README.md:1-43` — Confirms `../ewa-reference` is a Website Extractor clone (`2026-11-11`).
- `../ewa-reference/.htaccess:18-21` — Local replica rewrite rule `^([a-fA-F0-9]{8})$ verify.php?code=$1`.
- `../ewa-reference/router.php:26-36` — Local replica PHP built-in router matching `^[a-fA-F0-9]{8}$` and `^warrant-[0-9]+$`.
- `../ewa-reference/config/database.php:87-108` — Local replica `warrants` DDL (`hash_code VARCHAR(32) UNIQUE NOT NULL`; no `uuid`, `pdf_path`, or `pdf_url` columns).
- `../ewa-reference/api/warrants/create.php:36-40, 82-89` — Local replica 8-char hex `hash_code` generation and `verify_url: "/{$hashCode}"`.
- `../ewa-reference/verify.php:4-20, 64-78, 131-138` — Local replica verification HTML (uses `api.qrserver.com` on L77; diverges from live production).
- `../ewa-reference/pages/business/warrants.php:97-99` — Local replica warrants table linking to `/<hash_code>`.
- `../ewa-reference/pages/business/create-warrant.php:21, 151-168` & `../ewa-reference/js/app.js:887-1087` — `html5-qrcode@2.3.8` used for IMEI/serial barcode scanning only.
- `../ewa-reference/index.html:130-132, 380` — Marketing copy advertising PDF & PNG warranty card export.
- `../ewa-reference/warranty_10860_20261111.pdf` (raw PDF metadata) — `%PDF-1.7`, `/Producer: dompdf 2.0.8 + CPDF`, `/CreationDate: D:20261111120403+03'00'`.
- `../ewa-reference/ewarrant-openapi.yaml:45-400, 639-645, 678-688` — Confirms 0 QR/verify/PDF/PNG endpoints and documents `WebSessionRequest` (`view-warrant` + `resource: uuid`).
- `docs/discovery/network-analysis.md:73-75` — HAR 3 SMS timestamp (`2026-11-11 12:03:11`) and short-link format (`https://ewarrant.co.tz/[REDACTED_HASH]`).
- `reports/video-navigation-review/video-analysis.md:118` — Cashier permission switch `Export Warrants`.
- `docs/task-reports/TASK_006A_FULL_PRODUCTION_API_AUDIT_REPORT.md` (§11–§12) — Cross-checked OpenAPI v1 QR & PDF audit.
