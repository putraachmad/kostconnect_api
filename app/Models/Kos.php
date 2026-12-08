<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Storage;

class Kos extends Model
{
    const UPDATED_AT = null;

    protected $table = 'kos';
    protected $primaryKey = 'id_kos';
    protected $fillable = ['id_admin', 'nama_kos', 'alamat', 'kota', 'jenis_kos', 'deskripsi', 'foto_kos'];
    protected $appends = ['foto_url'];

    public function getFotoUrlAttribute(): ?string
    {
        return $this->foto_kos ? Storage::disk('public')->url($this->foto_kos) : null;
    }

    public function admin()
    {
        return $this->belongsTo(Pengguna::class, 'id_admin', 'id_pengguna');
    }

    public function kamar()
    {
        return $this->hasMany(Kamar::class, 'id_kos', 'id_kos');
    }
}
