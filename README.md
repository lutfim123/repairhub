# RepairHub — Pemesanan dan Monitoring Servis Elektronik (Kelompok 8)

Repository proyek **Kelompok 8** untuk mata kuliah **Mobile Programming** (Universitas Hasyim Asy'ari Tebuireng Jombang).

## Anggota Kelompok 8 (Teknik Informatika 5A)
* **Muhammad Lutfi Maulana** (NIM: `2495114039`)
* **Ahmad Faizal Bahri** (NIM: `2495114009`)

## Struktur Repository

| Folder | Status | Deskripsi |
| --- | --- | --- |
| `repairhub-api/` | Selesai (Sesi 13) | Backend **Laravel 13 REST API** + **Laravel Sanctum** + **MySQL** (Target Backend poin 70–79), lengkap dengan seeder, PHPUnit feature tests, dan Postman Collection. |
| `repairhub-mobile/` | Tahap Berikutnya | Rencana frontend aplikasi mobile **Flutter** (Client-Server). |

## Menjalankan Backend (`repairhub-api`) Setelah Clone

1. Masuk ke folder backend dan install dependensi Composer:
   ```bash
   cd repairhub-api
   composer install
   ```
2. Salin file environment dan generate application key:
   ```bash
   copy .env.example .env
   php artisan key:generate
   ```
   *(Di Linux/macOS gunakan `cp .env.example .env`)*
3. Pastikan MySQL aktif (`127.0.0.1:3306`) dan buat database bernama `repairhub_db` (sesuai `.env`), lalu jalankan migrasi, seeder, dan storage link:
   ```bash
   php artisan migrate --seed
   php artisan storage:link
   ```
4. Jalankan server lokal:
   ```bash
   php artisan serve
   ```
5. Jalankan automated test:
   ```bash
   php artisan test
   ```

Detail lengkap daftar endpoint (Target 70–79), kredensial seeder, dan panduan pengujian Postman tersedia di [`repairhub-api/README.md`](repairhub-api/README.md).
