# RepairHub — Electronic Repair Booking & Monitoring Platform

**RepairHub** is a full-stack mobile platform for electronic device repair booking, workshop queue operations, and real-time service progress tracking. Built with a **Client-Server** architecture pairing **Flutter (Material 3)** for mobile and **Laravel 13 + Sanctum + MySQL** for the REST API.

> Developed by **Kelompok 8 — Teknik Informatika (5A)**, Universitas Hasyim Asy'ari Tebuireng Jombang, as a practical Mobile Programming capstone project structured for production readiness and technical portfolio presentation.

---

## Architecture & Modules

| Module | Stack | Status | Highlights |
| --- | --- | --- | --- |
| [`repairhub-api/`](repairhub-api/README.md) | Laravel 13, Sanctum, Bcrypt, MySQL, Docker | **Complete** | REST API (16+ routes across 12 core features), 6 relational tables, seeders, `Dockerfile` ready, 7 PHPUnit tests (93 assertions), & Postman Collection |
| [`repairhub-mobile/`](repairhub-mobile/README.md) | Flutter (`Dart ^3.13.4`), Material 3, `http` | **Complete (Integrated)** | 18 screens & sheets for **Customer** and **Admin / Technician** roles, Sanctum REST integration, multipart photo upload, offline error banner, & 8 widget tests |
| [`QA/`](QA/README.md) | QA Skill Discovery & Automation | **Complete (Discovery & Handover)** | Application discovery inventory, role-permission matrix, navigation flow diagram, test case traceability (`TC001`–`TC018`), & resolved bug log |

---

## Core Capabilities

### Customer Experience
- **Unified Authentication & Profile Management:** Registration, login, profile updates, and password changes with field-level validation.
- **Home & Live Progress Tracking:** Horizontal swipeable active ticket cards featuring a **5-step progress rail** (`Diajukan` → `Diterima` → `Dikerjakan` → `Pembayaran` → `Selesai`), category shortcuts, and recently added services.
- **Service Catalog & Multi-Service Booking:** Real-time keyword search, category chips, price range & sort bottom sheet, multi-item selection bar, device details, complaint notes, and mandatory damage photo upload with full-screen lightbox preview.
- **Service History & Notifications:** Filterable 7-status ticket tracking (`Menunggu Konfirmasi`, `Diterima`, `Dikerjakan`, `Menunggu Pembayaran`, `Selesai`, `Ditolak`, `Dibatalkan`), cancellation confirmation, and unread status notifications.

### Admin & Technician Operations
- **Queue Management:** Segmented operational queue (`Baru`, `Diterima`, `Diperbaiki`, `Bayar`) with summary revenue metrics, quick inline **Terima / Tolak** actions, and mandatory rejection reason validation.
- **Workflow & Pricing Control:** Step-by-step repair status progression, technician notes, and final cost (`Biaya Akhir`) adjustment prior to customer payment confirmation.
- **Catalog Administration:** Full CRUD flows for device categories and repair service items, including instant active/inactive availability toggling.

---

## Design & Engineering Highlights (`repairhub-mobile`)
- **Design System (*Tidy Counter*):** Warm paper canvas (`#F6F4EE`), hairline-bordered ticket-stub cards (`#FFFFFF`, `1px` `#E3DFD3`), primary solder teal-green (`#0A5C4A`), lime status highlights (`#CBF36A`), paired with **Bricolage Grotesque**, **Plus Jakarta Sans**, and **JetBrains Mono** (`tabularFigures` for Rupiah formatting).
- **Motion System & Accessibility:** Centralized motion tokens (`press` 80 ms, `stateChange` 120 ms, `expand` 160 ms, `sheetEnter` 220 ms, `sheetExit` 160 ms), zero drop shadows or gradients, minimum `48 px` touch targets, screen-reader `Semantics(liveRegion: true)`, Android 13+ predictive back support, and `MediaQuery.disableAnimationsOf(context)` reduced-motion compliance.
- **REST API & Offline Resilience:** `repairhub-mobile` connects directly to `repairhub-api` via `http` (`Bearer` Sanctum tokens persisted in `shared_preferences`), `image_picker` multipart uploads, runtime server URL configuration (`Atur Server API`), pull-to-refresh across lists, and an inline offline warning banner (`OfflineConnectionBanner`).

---

## Repository Structure

```text
repairhub/
├── repairhub-api/       # Laravel 13 REST API, migrations, seeders, PHPUnit tests, Postman
├── repairhub-mobile/    # Flutter mobile app (Customer & Admin flows, theme, motion, tests)
├── QA/                  # QA Skill workspace: RepairHub discovery, traceability matrix, bug log
└── README.md            # Project overview and setup documentation
```

---

## Quick Start

### 1. Backend API (`repairhub-api`)
```bash
cd repairhub-api
composer install
copy .env.example .env   # Linux/macOS: cp .env.example .env
php artisan key:generate
# Create MySQL database `repairhub_db`, then run:
php artisan migrate --seed
php artisan storage:link
php artisan serve
php artisan test
```
Full endpoint matrix, seeded test accounts, and Postman instructions are documented in [`repairhub-api/README.md`](repairhub-api/README.md).

### 2. Mobile App (`repairhub-mobile`)
```bash
cd repairhub-mobile
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api
```
*(You can also change the API Base URL anytime inside the app via the **Atur Server API** button on the login or profile screen).*

**Seeded Test Accounts (`php artisan migrate --seed`):**
- **Customer:** `user@repairhub.id` · `User123!`
- **Admin / Technician:** `admin@repairhub.id` · `Admin123!`

---

## Engineering Team (Kelompok 8)

| Name | Student ID (NIM) | Focus Area |
| --- | --- | --- |
| **Muhammad Lutfi Maulana** | `2495114039` | Mobile Frontend Architecture, Design System, & API Integration |
| **Ahmad Faizal Bahri** | `2495114009` | Backend REST API, Database Schema, & Quality Assurance |
