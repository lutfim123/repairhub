# RepairHub — Electronic Repair Booking & Monitoring Platform

> Aplikasi Pemesanan dan Monitoring Servis Perangkat Elektronik berbasis arsitektur **Client-Server** menggunakan **Laravel 13 REST API** (Backend), **MySQL** (Database), dan **Flutter** (Frontend Mobile — dalam pengembangan).

Repository ini dikembangkan oleh **Kelompok 8 (Teknik Informatika 5A)**, Universitas Hasyim Asy'ari Tebuireng Jombang, untuk mata kuliah **Mobile Programming**.

---

## Tim Pengembang (Kelompok 8)

| Peran / Anggota | Nama | NIM |
| --- | --- | --- |
| Anggota 1 | Muhammad Lutfi Maulana | `2495114039` |
| Anggota 2 | Ahmad Faizal Bahri | `2495114009` |

---

## Arsitektur & Status Modul

| Modul / Direktori | Stack | Status | Cakupan |
| --- | --- | --- | --- |
| [`repairhub-api/`](repairhub-api/README.md) | Laravel 13, Sanctum, Bcrypt, MySQL | **Selesai (Sesi 13)** | REST API lengkap (Target Backend poin 70–79), 6 tabel relasional, seeder, 7 PHPUnit tests (93 assertions), & Postman Collection |
| `repairhub-mobile/` | Flutter (Material Design) | **Tahap Berikutnya** | Aplikasi mobile untuk peran **User (Pelanggan)** dan **Admin (Teknisi)** |

---

## Ringkasan Fitur & Entitas Database

Backend dirancang berdasarkan 12 standar fitur wajib dengan dua role pengguna (`admin` dan `user`) serta 6 tabel utama pada MySQL (`repairhub_db`):

* **`users`** — Data akun `user` dan `admin`, profil lengkap (`phone`, `address`, `avatar`), autentikasi token **Laravel Sanctum** dan hash **Bcrypt**.
* **`categories`** — Data master kategori perangkat elektronik (Smartphone / HP, Laptop, Televisi, AC).
* **`items`** — Data master layanan perbaikan, estimasi tarif (`estimated_price`), estimasi durasi, gambar layanan, dan status aktif (`is_active`).
* **`transactions`** — Data pengajuan servis pelanggan, foto kerusakan perangkat (`device_photo`), pelacakan 7 status (`pending`, `accepted`, `rejected`, `in_progress`, `waiting_payment`, `completed`, `cancelled`), catatan teknisi, alasan penolakan, dan biaya akhir (`final_cost`).
* **`transaction_details`** — Rincian multi-layanan pada setiap pengajuan servis beserta `unit_price` dan `subtotal` yang dihitung aman di backend.
* **`notifications`** — Notifikasi otomatis untuk perubahan status servis maupun pengajuan masuk.

---

## Menjalankan Backend (`repairhub-api`) Secara Lokal

1. **Clone repository dan masuk ke direktori backend:**
   ```bash
   git clone https://github.com/lutfim123/repairhub.git
   cd repairhub/repairhub-api
   composer install
   ```
2. **Konfigurasi environment:**
   ```bash
   copy .env.example .env
   php artisan key:generate
   ```
   *(Pengguna Linux/macOS: gunakan `cp .env.example .env`)*
3. **Siapkan database MySQL:**
   * Pastikan MySQL aktif (`127.0.0.1:3306`) dan buat database `repairhub_db`:
     ```sql
     CREATE DATABASE IF NOT EXISTS repairhub_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
     ```
   * Sesuaikan `DB_USERNAME` dan `DB_PASSWORD` pada `.env` bila berbeda.
4. **Migrasi, seeding, dan storage symlink:**
   ```bash
   php artisan migrate --seed
   php artisan storage:link
   ```
5. **Jalankan server lokal & pengujian:**
   ```bash
   php artisan serve
   php artisan test
   ```

---

## Dokumentasi API & Pengujian Postman

Seluruh detail endpoint (Target **70–79**), kredensial akun seeder, serta panduan pengujian menggunakan file di `repairhub-api/postman/` tersedia di [`repairhub-api/README.md`](repairhub-api/README.md).
