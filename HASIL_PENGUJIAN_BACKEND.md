# Hasil Pengujian Backend KostConnect

## Lingkungan

- Laravel 13.44.1
- PHP 8.4.20
- MySQL 8.0.30
- Database: `kostconnect`

## Pengujian otomatis

Jalankan dari folder proyek:

```powershell
php artisan test
```

Pengujian autentikasi API di `tests/Feature/AuthApiTest.php` memeriksa:

**Hasil aktual:** 6 tes lulus, 18 assertion lulus.

| Skenario | Hasil yang diharapkan |
|---|---|
| Login dengan email dan password valid | HTTP 200, token dan data pengguna dikembalikan; token dapat dipakai untuk `GET /api/me` |
| Login dengan password salah | HTTP 401 |
| Login tanpa email/password | HTTP 422 |
| Mengakses endpoint login dengan metode GET | HTTP 405 karena login hanya menerima POST |

## Pemeriksaan backend

| Pemeriksaan | Hasil |
|---|---|
| `php artisan route:list` | Berhasil; 32 route terdaftar |
| `php artisan migrate:status` | Kedua migrasi berstatus `Ran` |
| Koneksi database | Berhasil tersambung ke MySQL `kostconnect` |
| `GET /` dan `GET /up` | HTTP 200 |
| `GET /api/dashboard` tanpa token dengan header `Accept: application/json` | HTTP 401; sesuai karena endpoint memerlukan autentikasi |

## Tes login langsung

Tes HTTP menggunakan akun contoh Admin berhasil:

| Permintaan | Hasil aktual |
|---|---|
| `POST /api/login` dengan kredensial valid | HTTP 200; token dan data pengguna diterima |
| `GET /api/me` menggunakan token hasil login | HTTP 200; identitas pengguna sesuai |
| `POST /api/logout` menggunakan token yang sama | HTTP 200; token tes dinonaktifkan |

Token tidak dicantumkan dalam laporan karena bersifat rahasia.

## Catatan pengujian

`GET /api/login` di address bar browser bukan cara mengirim data login. Browser mengirim metode GET, sedangkan endpoint login adalah `POST /api/login` dan memerlukan JSON berisi `email` serta `password`. Respons 405 untuk GET merupakan perilaku yang diharapkan, bukan kegagalan server.

Untuk tes manual, gunakan Thunder Client atau Postman dan pilih metode POST, URL `http://127.0.0.1:8000/api/login`, header `Accept: application/json`, lalu kirim JSON:

```json
{
  "email": "email-terdaftar@example.com",
  "password": "password-akun"
}
```
