# RepairHub REST API (`repairhub-api`)

Modul backend untuk proyek **RepairHub — Electronic Repair Booking & Monitoring Platform** (Kelompok 8), diimplementasikan menggunakan **Laravel 13 REST API**, **Laravel Sanctum**, **Bcrypt**, dan **MySQL** sesuai **Target Backend Sesi 13 (Poin 70–79)** serta **Dokumen Perancangan Aplikasi Mobile RepairHub**.

---

## Instalasi & Setup Lokal

1. **Install dependensi PHP:**
   ```bash
   composer install
   ```
2. **Salin konfigurasi environment dan generate key:**
   ```bash
   copy .env.example .env
   php artisan key:generate
   ```
   *(Di Linux/macOS gunakan `cp .env.example .env`)*
3. **Siapkan MySQL:**
   Pastikan MySQL aktif di `127.0.0.1:3306` dan buat database `repairhub_db` (atau sesuaikan nilai `DB_*` di `.env`):
   ```sql
   CREATE DATABASE IF NOT EXISTS repairhub_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
   ```
4. **Jalankan migrasi, seeder, dan storage link:**
   ```bash
   php artisan migrate --seed
   php artisan storage:link
   ```
5. **Jalankan server API lokal:**
   ```bash
   php artisan serve
   ```

---

## Akun Seeder Bawaan

| Role | Email | Password |
| --- | --- | --- |
| `admin` | `admin@repairhub.id` | `Admin123!` |
| `user` | `user@repairhub.id` | `User123!` |
| `user` | `faizal@repairhub.id` | `User123!` |

---

## Pemetaan Endpoint ke Target Backend (Poin 70–79)

| Target | Method & Endpoint | Akses | Keterangan |
| --- | --- | --- | --- |
| 70 | `POST /api/register` | Publik | Registrasi pelanggan baru (`role` selalu dikunci menjadi `user`) |
| 70 | `POST /api/login` | Publik | Login User/Admin, menghasilkan Sanctum Bearer token |
| 70 | `POST /api/logout` | Auth | Menghapus token sesi aktif |
| 71 | `GET /api/dashboard` | Auth | Dashboard sesuai role (User / Admin) |
| 71 | `GET /api/admin/dashboard` | Admin | Ringkasan statistik pesanan, layanan, dan pendapatan |
| 72 | `GET /api/categories`, `GET /api/categories/{id}` | Publik | Daftar & detail kategori perangkat elektronik |
| 72 | `POST /api/categories`, `PUT\|POST /api/categories/{id}`, `DELETE /api/categories/{id}` | Admin | CRUD kategori perangkat + upload ikon |
| 73 | `POST /api/items`, `PUT\|POST /api/items/{id}`, `DELETE /api/items/{id}` | Admin | CRUD layanan perbaikan, tarif, durasi, & gambar |
| 74 | `GET /api/items`, `GET /api/items/{id}` | Publik | Search, filter (`category_id`, `min_price`, `max_price`), sort, detail |
| 75 | `POST /api/transactions`, `POST /api/transactions/{id}/photo` | User | Pengajuan servis (multi-layanan) + wajib upload `device_photo` |
| 76 | `POST /api/transactions/{id}/accept`, `POST /api/transactions/{id}/reject` | Admin | Terima / tolak permintaan (`rejection_reason` wajib saat ditolak) |
| 77 | `PATCH\|PUT /api/transactions/{id}/status` | Admin | Update status (`in_progress`, `waiting_payment`, `completed`), `technician_notes`, `final_cost` |
| 78 | `GET /api/transactions`, `GET /api/transactions/history`, `GET /api/transactions/{id}` | Auth | Daftar, search, filter status, riwayat (`?scope=finished`), detail transaksi |
| 78 | `POST /api/transactions/{id}/cancel` | User | Batalkan pengajuan sebelum perbaikan dimulai (`pending`/`accepted`) |
| 78 | `GET /api/notifications`, `PATCH /api/notifications/{id}/read`, `PATCH /api/notifications/read-all` | Auth | Daftar notifikasi perkembangan status + tandai dibaca |
| 79 | `GET /api/profile`, `PUT\|POST /api/profile`, `PUT /api/profile/password` | Auth | Lihat profil, update profil + avatar, ganti password |

---

## Pengujian dengan Postman & PHPUnit

1. Jalankan `php artisan serve` di terminal.
2. Buka **Postman**, lalu import kedua file berikut:
   * `postman/RepairHub_API.postman_collection.json`
   * `postman/RepairHub_Local.postman_environment.json`
3. Pilih environment **RepairHub Local Environment** di pojok kanan atas Postman.
4. Pada 4 request upload foto (`User - Ajukan Servis & Upload Foto`, `User - Ganti Foto Perangkat`, `User - Ajukan Servis (Untuk Skenario Reject)`, `User - Ajukan Servis (Untuk Skenario Cancel)`), pilih file `postman/sample-device-test.png` pada kolom `device_photo`.
5. Jalankan satu per satu sesuai urutan folder **70 → 79**, atau klik **Run Collection** (*Collection Runner*) untuk mengeksekusi seluruh test script Postman secara otomatis.
6. Untuk menjalankan test otomatis PHPUnit:
   ```bash
   php artisan test
   ```
