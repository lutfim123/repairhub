# RepairHub — Electronic Repair Booking & Monitoring Platform

**RepairHub** is a full-stack mobile platform for electronic device repair booking, workshop queue operations, and real-time service progress tracking. Built with a **Client-Server** architecture pairing **Flutter (Material 3)** for mobile and **Laravel 13 + Sanctum + MySQL** for the REST API.

> Developed by **Kelompok 8 — Teknik Informatika (5A)**, Universitas Hasyim Asy'ari Tebuireng Jombang, as a practical Mobile Programming capstone project structured for production readiness and technical portfolio presentation.

---

## Architecture & Modules

| Module | Stack | Status | Highlights |
| --- | --- | --- | --- |
| [`repairhub-api/`](repairhub-api/README.md) | Laravel 13, Sanctum, Bcrypt, MySQL | **Complete** | REST API (16+ routes across 12 core features), 6 relational tables, seeders, 7 PHPUnit feature tests (93 assertions), & Postman Collection |
| [`repairhub-mobile/`](repairhub-mobile/README.md) | Flutter (`Dart ^3.13.4`), Material 3 | **Complete (UI)** | 18 screens & modal sheets for **Customer** and **Admin / Technician** roles, custom *Tidy Counter* design system, 6 motion primitives, & 7 automated widget tests |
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
- **Current Integration Mode:** `repairhub-mobile` runs out-of-the-box using an in-memory state store (`RepairHubStore`) mirrored after the `repairhub-api` schema for immediate UI/UX evaluation and testing prior to HTTP Sanctum binding.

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
flutter run
```
**Demo Role Login (In-Memory Store):**
- **Customer:** any valid email without `admin` (e.g. `rina.kartika@email.id`) + non-empty password.
- **Admin / Technician:** any valid email containing `admin` (e.g. `admin@repairhub.id`) + non-empty password.

---

## Engineering Team (Kelompok 8)

| Name | Student ID (NIM) | Focus Area |
| --- | --- | --- |
| **Muhammad Lutfi Maulana** | `2495114039` | Mobile Frontend Architecture, Design System, & API Integration |
| **Ahmad Faizal Bahri** | `2495114009` | Backend REST API, Database Schema, & Quality Assurance |
