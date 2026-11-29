<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class KategoriKamar extends Model
{
    public $timestamps = false;

    protected $table = 'kategori_kamar';
    protected $primaryKey = 'id_kategori';
    protected $fillable = ['nama_kategori', 'deskripsi'];

    public function tipe()
    {
        return $this->hasMany(TipeKamar::class, 'id_kategori', 'id_kategori');
    }
}
