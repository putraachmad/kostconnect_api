# KostConnect — Source Code (Flutter + Laravel + MySQL)

Implementasi dari dokumen *Perancangan Sistem dan Database* KostConnect.
Dua peran: **Admin** (pemilik kos) dan **User** (penyewa).

```
kostconnect/
├── backend/   -> file Laravel (migration, model, controller, route, seeder)
└── mobile/    -> aplikasi Flutter (lib/ + pubspec.yaml)
```

## 1. Backend (Laravel 11/12, PHP 8.2+, MySQL)

Folder `backend/` hanya berisi file yang kita buat; kerangka Laravel dibuat dengan Composer.

```bash
# 1. buat proyek Laravel + pasang Sanctum (autentikasi token)
composer create-project laravel/laravel kostconnect-api
cd kostconnect-api
php artisan install:api

# 2. hapus migration users bawaan (kita memakai tabel `pengguna`)
rm database/migrations/0001_01_01_000000_create_users_table.php

# 3. salin isi folder backend/ ke dalam proyek (timpa bootstrap/app.php)
cp -R /path/ke/kostconnect/backend/app/.       app/
cp -R /path/ke/kostconnect/backend/bootstrap/. bootstrap/
cp -R /path/ke/kostconnect/backend/database/.  database/
cp -R /path/ke/kostconnect/backend/routes/.    routes/

# 4. atur .env (lihat backend/.env.example.txt), lalu buat database kosong "kostconnect" di MySQL

# 5. migrasi, data awal, dan link penyimpanan foto
php artisan migrate --seed
php artisan storage:link

# 6. jalankan server (0.0.0.0 agar bisa diakses emulator / HP)
php artisan serve --host=0.0.0.0 --port=8000
```

Akun contoh (dari seeder), password keduanya `password`:

| Peran | Email |
|-------|-------|
| Admin | admin@kostconnect.test |
| User  | user@kostconnect.test |

### Daftar endpoint (`/api`, Bearer token kecuali register/login)

| Metode & path | Peran | Fitur |
|---|---|---|
| POST `/register` | publik (membuat User) | 1 |
| POST `/login`, POST `/logout`, GET `/me` | semua | 1 |
| GET `/dashboard` | semua | 2 |
| GET `/kategori` | semua | 3 |
| POST/PUT/DELETE `/kategori`, `/tipe` | Admin | 3 |
| GET `/kamar` (`q`, `id_kategori`, `id_tipe`, `harga_min`, `harga_max`, `status`) | semua | 4, 5 |
| GET `/kamar/{id}` (foto + fasilitas) | semua | 6 |
| POST `/pemesanan` | User | 7 |
| POST `/kamar`, PUT `/kamar/{id}` (multipart + foto), DELETE `/kamar/{id}`, DELETE `/foto/{id}` | Admin | 8 |
| GET `/pemesanan?status=menunggu`, POST `/pemesanan/{id}/terima`, `/tolak` | Admin | 9 |
| PATCH `/kamar/{id}/status` | Admin | 10 |
| GET `/notifikasi` (otomatis menandai sudah dibaca) | semua | 11 |
| GET `/pemesanan` (riwayat sesuai peran) | semua | 12 |

Aturan bisnis yang diterapkan: pemesanan baru berstatus `menunggu` dan memicu notifikasi ke Admin;
saat diterima status kamar otomatis `terisi` dan User mendapat notifikasi; saat ditolak wajib alasan;
kategori/tipe yang masih dipakai tidak dapat dihapus; kamar yang pernah dipesan tidak dapat dihapus.

## 2. Aplikasi Flutter (Flutter 3.22+ / Dart 3.3+)

```bash
flutter create kostconnect
cd kostconnect
# ganti folder lib/ dan pubspec.yaml dengan milik mobile/ lalu:
flutter pub get
```

1. Ubah alamat server di `lib/config.dart`
   (emulator Android: `http://10.0.2.2:8000`; HP fisik: `http://IP-laptop:8000`).
2. `android/app/src/main/AndroidManifest.xml`, di dalam `<manifest>` tambahkan
   `<uses-permission android:name="android.permission.INTERNET"/>` dan pada tag `<application>`
   tambahkan `android:usesCleartextTraffic="true"` (karena server development memakai http).
3. Jalankan: `flutter run`.

### Pemetaan fitur ke layar

| Fitur | File Flutter |
|---|---|
| 1 Registrasi & login | `screens/auth_screens.dart` |
| 2 Dashboard informasi kos | `screens/dashboard_screen.dart` |
| 3 Kategori & tipe kamar | `screens/kategori_screen.dart` |
| 4, 5, 6, 7 Daftar, cari/filter, detail, pengajuan | `screens/kamar_screens.dart` |
| 8, 10 Kelola kamar & status ketersediaan | `screens/admin_screens.dart` (`KelolaKamarScreen`, `KamarFormScreen`) |
| 9 Terima/tolak pemesanan | `screens/admin_screens.dart` (`PesananMasukScreen`) |
| 11, 12 Notifikasi & riwayat | `screens/riwayat_notifikasi_screens.dart` |
