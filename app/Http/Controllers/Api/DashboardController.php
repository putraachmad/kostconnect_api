<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Kos;
use App\Models\Pemesanan;
use Illuminate\Http\Request;

class DashboardController extends Controller
{
    public function index(Request $request)
    {
        $user = $request->user();

        $kos = Kos::query()
            ->withCount([
                'kamar',
                'kamar as kamar_tersedia_count' => fn ($q) => $q->where('status_ketersediaan', 'tersedia'),
            ])
            ->withMin('kamar', 'harga_per_bulan');

        $menunggu = Pemesanan::where('status_pemesanan', 'menunggu');

        if ($user->isAdmin()) {
            $kos->where('id_admin', $user->id_pengguna);
            $menunggu->whereHas('kamar.kos', fn ($k) => $k->where('id_admin', $user->id_pengguna));
        } else {
            $menunggu->where('id_user', $user->id_pengguna);
        }

        return [
            'role' => $user->peran,
            'kos' => $kos->get(),
            'pemesanan_menunggu' => $menunggu->count(),
            'notifikasi_belum_dibaca' => $user->notifikasi()->where('status_baca', 'belum')->count(),
        ];
    }

    /** Daftar kos milik Admin (dipakai pada form data kamar). */
    public function kosSaya(Request $request)
    {
        return Kos::where('id_admin', $request->user()->id_pengguna)->orderBy('nama_kos')->get();
    }
}
