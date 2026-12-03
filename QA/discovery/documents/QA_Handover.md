# QA Handover & Test Case Catalog — RepairHub Mobile Frontend

## 1. Automated Verification Summary (Verified)
- **Static Analysis (`flutter analyze --no-pub --suppress-analytics`):** `PASS` (`No issues found!`)
- **Widget & Overflow Suite (`flutter test --no-pub --suppress-analytics`):** `PASS` (`7 / 7` tests passed at `390x844` baseline):
  1. `StatusPill` transitions status and updates semantic `liveRegion` label cleanly in `120 ms`.
  2. `ProgressRail` animates only the newly reached step segment left-to-right.
  3. `RupiahText` formats dot separators (`Rp 450.000`) with `tabularFigures`.
  4. Reduced motion (`MediaQuery.disableAnimations = true`) zeroes all animation durations.
  5. `AuthScreen` toggles `Masuk` / `Daftar` with all required validation fields.
  6. Customer flow traverses Home, Catalog multi-select, Submit Service, Tickets (`Servis Saya`), Profile, and `Ubah kata sandi` bottom sheet under simulated soft keyboard (`viewInsets` `300 px`) with zero overflow.
  7. Admin flow verifies Queue acceptance (`Terima`), `Semua Servis`, and `Tambah kategori` sheet with zero overflow.

## 2. Functional Test Case Baseline (`TC001` – `TC018`)
| ID | Module | Role | Type | Summary | Expected Result |
| --- | --- | --- | --- | --- | --- |
| `TC001` | `MOD-01` | Public | Positive | Login via `Masuk` (`rina.kartika@email.id`) | Routes to `CustomerShell` (`BERANDA`) |
| `TC002` | `MOD-01` | Public | Positive | Switch segment to `Daftar` | Extra registration fields reveal smoothly |
| `TC003` | `MOD-01` | Public | Negative | Submit empty/invalid email (`@` missing) | Submission blocked; inline red error shown |
| `TC004` | `MOD-02` | Customer | Positive | Inspect `BERANDA` hero card & latest services | `Halo, Rina`, `ProgressRail`, categories & CTA visible |
| `TC005` | `MOD-03` | Customer | Positive | Select 2 services in `LAYANAN` | Sticky bar shows `2 layanan dipilih · Rp ...` |
| `TC006` | `MOD-03` | Customer | Positive | Open filter icon on `LAYANAN` | `Filter & Urutkan` bottom sheet opens |
| `TC007` | `MOD-03` | Customer | Positive | Fill `Ajukan Servis` + choose photo -> submit | Ticket created as `Menunggu Konfirmasi` |
| `TC008` | `MOD-03` | Customer | Negative | Submit form missing required complaint/photo | Scrolls to missing field with red error text |
| `TC009` | `MOD-04` | Customer | Positive | Open active ticket in `SERVIS SAYA` | Shows 5-step `ProgressRail`, notes, and itemized services |
| `TC010` | `MOD-04` | Customer | UI | Tap damage photo thumbnail in `ServiceDetailScreen` | Photo opens in lightbox scrim |
| `TC011` | `MOD-04` | Customer | Positive | Tap `Batalkan pengajuan` on pending ticket | Confirmation dialog appears; status -> `Dibatalkan` |
| `TC012` | `MOD-02` | Customer | Positive | Open Notifications via bell icon & toggle `Belum dibaca` | Grouped notifications (`HARI INI`/`KEMARIN`) update |
| `TC013` | `MOD-01` | Customer | Positive | Open `Ubah kata sandi` sheet on `PROFIL` | Form remains scrollable above soft keyboard |
| `TC014` | `MOD-05` | Admin | Role | Login (`admin@repairhub.id`) -> view `ANTREAN` | Shows completed revenue summary & 4 queue tabs |
| `TC015` | `MOD-05` | Admin | Negative | Confirm reject with empty reason | Validation requires rejection reason text |
| `TC016` | `MOD-05` | Admin | Positive | Set `Biaya akhir` & advance to `Menunggu Pembayaran` | `StatusPill` transitions and total updates |
| `TC017` | `MOD-05` | Admin | Positive | Filter tickets across 7 statuses in `SERVIS` | Matching tickets render cleanly |
| `TC018` | `MOD-06` | Admin | Positive | Toggle item active switch & open `Tambah kategori` | Inactive badge dims item; category sheet opens |
