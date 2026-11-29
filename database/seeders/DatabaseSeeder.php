<?php

namespace Database\Seeders;

use App\Models\Fasilitas;
use App\Models\Kamar;
use App\Models\KategoriKamar;
use App\Models\Kos;
use App\Models\Pengguna;
use App\Models\TipeKamar;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        // Akun Admin (tidak dibuat lewat Registrasi) dan satu akun User contoh
        $admin = Pengguna::create([
            'nama_lengkap' => 'Admin KostConnect', 'email' => 'admin@kostconnect.test',
            'password' => 'password', 'no_telepon' => '081234567890', 'peran' => 'admin',
        ]);
        Pengguna::create([
            'nama_lengkap' => 'User Contoh', 'email' => 'user@kostconnect.test',
            'password' => 'password', 'no_telepon' => '081298765432', 'peran' => 'user',
        ]);

        $kos = Kos::create([
            'id_admin' => $admin->id_pengguna, 'nama_kos' => 'Kos Melati', 'kota' => 'Surabaya',
            'alamat' => 'Jl. Raya Kampus No. 10, Surabaya', 'jenis_kos' => 'campur',
            'deskripsi' => 'Kos nyaman dekat kampus. Jam malam 22.00, dilarang membawa tamu menginap.',
        ]);

        $eko = KategoriKamar::create(['nama_kategori' => 'Ekonomis', 'deskripsi' => 'Kamar sederhana dengan harga terjangkau']);
        $std = KategoriKamar::create(['nama_kategori' => 'Standar', 'deskripsi' => 'Kamar dengan fasilitas dasar lengkap']);
        $pre = KategoriKamar::create(['nama_kategori' => 'Premium', 'deskripsi' => 'Kamar luas dengan fasilitas lengkap']);

        $t1 = TipeKamar::create(['id_kategori' => $eko->id_kategori, 'nama_tipe' => 'Kamar mandi luar', 'ukuran' => '3x3 m']);
        $t2 = TipeKamar::create(['id_kategori' => $std->id_kategori, 'nama_tipe' => 'Kamar mandi dalam', 'ukuran' => '3x4 m']);
        $t3 = TipeKamar::create(['id_kategori' => $pre->id_kategori, 'nama_tipe' => 'Kamar mandi dalam + AC', 'ukuran' => '4x4 m']);

        $f = collect(['AC', 'Kasur', 'Lemari', 'Meja belajar', 'Kamar mandi dalam', 'WiFi', 'Kipas angin'])
            ->mapWithKeys(fn ($n) => [$n => Fasilitas::create(['nama_fasilitas' => $n])->id_fasilitas]);

        $rooms = [
            ['A1', $t1, 650000, ['Kasur', 'Lemari', 'Kipas angin', 'WiFi']],
            ['A2', $t1, 650000, ['Kasur', 'Lemari', 'Kipas angin', 'WiFi']],
            ['B1', $t2, 950000, ['Kasur', 'Lemari', 'Meja belajar', 'Kamar mandi dalam', 'WiFi']],
            ['B2', $t2, 950000, ['Kasur', 'Lemari', 'Meja belajar', 'Kamar mandi dalam', 'WiFi']],
            ['C1', $t3, 1500000, ['AC', 'Kasur', 'Lemari', 'Meja belajar', 'Kamar mandi dalam', 'WiFi']],
            ['C2', $t3, 1500000, ['AC', 'Kasur', 'Lemari', 'Meja belajar', 'Kamar mandi dalam', 'WiFi']],
        ];
        foreach ($rooms as [$no, $tipe, $harga, $fas]) {
            $k = Kamar::create([
                'id_kos' => $kos->id_kos, 'id_tipe' => $tipe->id_tipe, 'nomor_kamar' => $no,
                'harga_per_bulan' => $harga, 'status_ketersediaan' => 'tersedia',
                'deskripsi' => "Kamar {$no} di Kos Melati.",
            ]);
            $k->fasilitas()->sync(collect($fas)->map(fn ($n) => $f[$n])->all());
        }
    }
}
