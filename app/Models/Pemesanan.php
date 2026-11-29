<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Pemesanan extends Model
{
    const CREATED_AT = 'tanggal_pemesanan';
    const UPDATED_AT = null;

    protected $table = 'pemesanan';
    protected $primaryKey = 'id_pemesanan';
    protected $fillable = [
        'id_user', 'id_kamar', 'tanggal_mulai_sewa', 'durasi_sewa', 'total_harga', 'catatan',
        'status_pemesanan', 'alasan_penolakan', 'tanggal_diproses',
    ];

    public function penyewa()
    {
        return $this->belongsTo(Pengguna::class, 'id_user', 'id_pengguna');
    }

    public function kamar()
    {
        return $this->belongsTo(Kamar::class, 'id_kamar', 'id_kamar');
    }

    public function notifikasi()
    {
        return $this->hasMany(Notifikasi::class, 'id_pemesanan', 'id_pemesanan');
    }
}
