<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Storage;

class FotoKamar extends Model
{
    public $timestamps = false;

    protected $table = 'foto_kamar';
    protected $primaryKey = 'id_foto';
    protected $fillable = ['id_kamar', 'nama_file', 'is_utama'];
    protected $casts = ['is_utama' => 'boolean'];
    protected $appends = ['url'];

    public function getUrlAttribute(): string
    {
        return Storage::disk('public')->url($this->nama_file);
    }

    public function kamar()
    {
        return $this->belongsTo(Kamar::class, 'id_kamar', 'id_kamar');
    }
}
