<?php

namespace App\Models;

use Illuminate\Foundation\Auth\User as Authenticatable;
use Laravel\Sanctum\HasApiTokens;

class Pengguna extends Authenticatable
{
    use HasApiTokens;

    const UPDATED_AT = null;

    protected $table = 'pengguna';
    protected $primaryKey = 'id_pengguna';
    protected $fillable = ['nama_lengkap', 'email', 'password', 'no_telepon', 'peran'];
    protected $hidden = ['password'];
    protected $casts = ['password' => 'hashed'];

    public function isAdmin(): bool
    {
        return $this->peran === 'admin';
    }

    public function kos()
    {
        return $this->hasMany(Kos::class, 'id_admin', 'id_pengguna');
    }

    public function pemesanan()
    {
        return $this->hasMany(Pemesanan::class, 'id_user', 'id_pengguna');
    }

    public function notifikasi()
    {
        return $this->hasMany(Notifikasi::class, 'id_pengguna', 'id_pengguna');
    }
}
