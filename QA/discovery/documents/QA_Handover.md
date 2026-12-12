# QA Handover & Test Case Catalog — RepairHub Mobile & REST API

## 1. Automated Verification Summary (Verified)
- **Static Analysis (`flutter analyze --no-pub --suppress-analytics`):** `PASS` (`No issues found!`)
- **Flutter Widget, Integration & Offline Suite (`flutter test --no-pub --suppress-analytics`):** `PASS` (`8 / 8` tests passed at `390x844` baseline):
  1. `StatusPill` transitions status and updates semantic `liveRegion` label cleanly in `120 ms`.
  2. `ProgressRail` animates only the newly reached step segment left-to-right.
  3. `RupiahText` formats dot separators (`Rp 450.000`) with `tabularFigures`.
  4. Reduced motion (`MediaQuery.disableAnimations = true`) zeroes all animation durations.
  5. `AuthScreen` toggles `Masuk` / `Daftar` with all required validation fields.
  6. `api_offline_flow_test.dart` verifies 401 negative login, 200 positive login, offline `Tidak ada koneksi` warning banner, and `Coba lagi` recovery.
  7. Customer flow traverses Home, Catalog multi-select, Submit Service, Tickets (`Servis Saya`), Profile, and `Ubah kata sandi` bottom sheet under simulated soft keyboard (`viewInsets` `300 px`) with zero overflow.
  8. Admin flow verifies Queue acceptance (`Terima`), `Semua Servis`, and `Tambah kategori` sheet with zero overflow.
- **Playwright Live REST API QA Suite (`npx playwright test tests/01-repairhub-api.spec.js`):** `PASS` (`8 / 8` passed in `5.4s` against `https://repairhub-production-b4be83d5.up.railway.app`, mode `TEST_ENV=production` non-destructive):
  - `TC-API-01`: `GET /up` health check -> `200 OK`
  - `TC-API-02`: `GET /api/categories` -> `200 OK` (4 kategori perangkat)
  - `TC-API-03`: `GET /api/items` -> `200 OK` (daftar layanan + harga estimasi)
  - `TC-API-04`: `POST /api/login` password salah -> `401/422`, tanpa token
  - `TC-API-05`: `POST /api/login` payload kosong -> `422`
  - `TC-API-06`: `GET /api/dashboard` tanpa Bearer token -> `401 Unauthorized`
  - `TC-API-07`: Alur Pelanggan (`user@repairhub.id`: login, dashboard, transaksi, notifikasi, profil, role guard `/admin/dashboard` -> `403`, logout) -> `PASS`
  - `TC-API-08`: Alur Admin (`admin@repairhub.id`: login, admin dashboard, daftar transaksi, logout) -> `PASS`
  - Output nyata tersimpan di `QA/results/test-results.json`, `QA/results/run-info.json`, dan `QA/results/html/index.html`.

## 2. Functional Test Case Baseline (`TC001` – `TC018`)
| ID | Module | Role | Type | Summary | Expected Result |
| --- | --- | --- | --- | --- | --- |
| `TC001` | `MOD-01` | Public | Positive | Login via `Masuk` (`user@repairhub.id`) | Routes to `CustomerShell` (`BERANDA`) |
| `TC002` | `MOD-01` | Public | Positive | Switch segment to `Daftar` | Extra registration fields reveal smoothly |
| `TC003` | `MOD-01` | Public | Negative | Submit empty/invalid email or wrong password | Submission blocked / 401 inline error shown |
| `TC004` | `MOD-02` | Customer | Positive | Inspect `BERANDA` hero card & latest services | Greeting, `ProgressRail`, categories & CTA visible |
| `TC005` | `MOD-03` | Customer | Positive | Select 2 services in `LAYANAN` | Sticky bar shows `2 layanan dipilih · Rp ...` |
| `TC006` | `MOD-03` | Customer | Positive | Open filter icon on `LAYANAN` | `Filter & Urutkan` bottom sheet opens |
| `TC007` | `MOD-03` | Customer | Positive | Fill `Ajukan Servis` + choose photo -> submit | Ticket created as `Menunggu Konfirmasi` via API |
| `TC008` | `MOD-03` | Customer | Negative | Submit form missing required complaint/photo | Scrolls to missing field with red error text |
| `TC009` | `MOD-04` | Customer | Positive | Open active ticket in `SERVIS SAYA` | Shows 5-step `ProgressRail`, notes, and itemized services |
| `TC010` | `MOD-04` | Customer | UI | Tap damage photo thumbnail in `ServiceDetailScreen` | Photo opens in lightbox scrim |
| `TC011` | `MOD-04` | Customer | Positive | Tap `Batalkan pengajuan` on pending ticket | Confirmation dialog appears; status -> `Dibatalkan` |
| `TC012` | `MOD-02` | Customer | Positive | Open Notifications via bell icon & toggle `Belum dibaca` | Grouped notifications (`HARI INI`/`KEMARIN`) update |
| `TC013` | `MOD-01` | Customer | Positive | Open `Ubah kata sandi` sheet on `PROFIL` | Form remains scrollable above soft keyboard |
| `TC014` | `MOD-05` | Admin | Role | Login (`admin@repairhub.id`) -> view `ANTREAN` | Shows completed revenue summary & queue tabs |
| `TC015` | `MOD-05` | Admin | Negative | Confirm reject with empty reason | Validation requires rejection reason text |
| `TC016` | `MOD-05` | Admin | Positive | Set `Biaya akhir` & advance to `Menunggu Pembayaran` | `StatusPill` transitions and total updates |
| `TC017` | `MOD-05` | Admin | Positive | Filter tickets across 7 statuses in `SERVIS` | Matching tickets render cleanly |
| `TC018` | `MOD-06` | Admin | Positive | Toggle item active switch & open `Tambah kategori` | Inactive badge dims item; category sheet opens |

## 3. Verified Bug Log Reference (`QA/bugs/bugs.json`)
- `BUG-FE-01` (High, Verified Fixed): Duplicate Hero tags across `IndexedStack` tabs.
- `BUG-FE-02` (Medium, Verified Fixed): RenderFlex horizontal overflow in dense cards at `390x844`.
- `BUG-BE-01` (Critical, Verified Fixed): Railway build root directory & MySQL migration `SQLSTATE[HY000] [2002]`.
- `BUG-FE-03` (High, Verified Fixed): Mock-only client & unused `windows/` symlink error replaced with live `RepairHubApiClient` + offline banner.
