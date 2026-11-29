<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;

class NotifikasiController extends Controller
{
    /** Menampilkan notifikasi lalu menandainya sudah dibaca (sesuai Activity Diagram 9). */
    public function index(Request $request)
    {
        $user = $request->user();

        $items = $user->notifikasi()
            ->orderByDesc('tanggal_kirim')
            ->orderByDesc('id_notifikasi')
            ->get();

        $user->notifikasi()->where('status_baca', 'belum')->update(['status_baca' => 'sudah']);

        return $items; // status_baca pada respons masih nilai sebelum ditandai, agar UI bisa menyorot yang baru
    }
}
