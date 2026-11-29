<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Notifikasi extends Model
{
    const CREATED_AT = 'tanggal_kirim';
    const UPDATED_AT = null;

    protected $table = 'notifikasi';
    protected $primaryKey = 'id_notifikasi';
    protected $fillable = ['id_pengguna', 'id_pemesanan', 'judul', 'pesan', 'status_baca'];

    /** Dibuat oleh sistem (use case "Mengirim Notifikasi Status Pemesanan"). */
    public static function kirim(int $idPengguna, int $idPemesanan, string $judul, string $pesan): self
    {
        return static::create([
            'id_pengguna' => $idPengguna,
            'id_pemesanan' => $idPemesanan,
            'judul' => $judul,
            'pesan' => $pesan,
            'status_baca' => 'belum',
        ]);
    }
}
