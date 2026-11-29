<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class TipeKamar extends Model
{
    public $timestamps = false;

    protected $table = 'tipe_kamar';
    protected $primaryKey = 'id_tipe';
    protected $fillable = ['id_kategori', 'nama_tipe', 'ukuran', 'deskripsi'];

    public function kategori()
    {
        return $this->belongsTo(KategoriKamar::class, 'id_kategori', 'id_kategori');
    }

    public function kamar()
    {
        return $this->hasMany(Kamar::class, 'id_tipe', 'id_tipe');
    }
}
