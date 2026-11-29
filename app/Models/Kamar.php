<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Kamar extends Model
{
    protected $table = 'kamar';
    protected $primaryKey = 'id_kamar';
    protected $fillable = ['id_kos', 'id_tipe', 'nomor_kamar', 'harga_per_bulan', 'deskripsi', 'status_ketersediaan'];
    protected $appends = ['foto_utama_url'];

    public function getFotoUtamaUrlAttribute(): ?string
    {
        $foto = $this->foto->firstWhere('is_utama', true) ?? $this->foto->first();
        return $foto?->url;
    }

    public function kos()
    {
        return $this->belongsTo(Kos::class, 'id_kos', 'id_kos');
    }

    public function tipe()
    {
        return $this->belongsTo(TipeKamar::class, 'id_tipe', 'id_tipe');
    }

    public function foto()
    {
        return $this->hasMany(FotoKamar::class, 'id_kamar', 'id_kamar');
    }

    public function fasilitas()
    {
        return $this->belongsToMany(Fasilitas::class, 'kamar_fasilitas', 'id_kamar', 'id_fasilitas');
    }

    public function pemesanan()
    {
        return $this->hasMany(Pemesanan::class, 'id_kamar', 'id_kamar');
    }
}
