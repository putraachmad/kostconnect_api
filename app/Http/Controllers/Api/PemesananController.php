<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Kamar;
use App\Models\Notifikasi;
use App\Models\Pemesanan;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class PemesananController extends Controller
{
    private const WITH = [
        'kamar:id_kamar,id_kos,id_tipe,nomor_kamar,harga_per_bulan,status_ketersediaan',
        'kamar.kos:id_kos,id_admin,nama_kos,kota',
        'kamar.tipe:id_tipe,nama_tipe,ukuran',
        'penyewa:id_pengguna,nama_lengkap,no_telepon',
    ];

    /**
     * Riwayat pemesanan (tabel pemesanan, tanpa tabel khusus riwayat).
     * User: pemesanan miliknya. Admin: pemesanan untuk kamar di kos miliknya.
     * ?status=menunggu dipakai untuk daftar pemesanan masuk.
     */
    public function index(Request $request)
    {
        $user = $request->user();
        $q = Pemesanan::with(self::WITH);

        if ($user->isAdmin()) {
            $q->whereHas('kamar.kos', fn ($k) => $k->where('id_admin', $user->id_pengguna));
        } else {
            $q->where('id_user', $user->id_pengguna);
        }
        if ($request->filled('status')) {
            $q->where('status_pemesanan', $request->query('status'));
        }

        return $q->orderByDesc('tanggal_pemesanan')->orderByDesc('id_pemesanan')->get();
    }

    public function show(Request $request, Pemesanan $pemesanan)
    {
        $pemesanan->load(self::WITH);
        $this->ensureAccess($request, $pemesanan);
        return $pemesanan;
    }

    /** Fitur 7: User mengajukan pemesanan -> status 'menunggu' + notifikasi ke Admin. */
    public function store(Request $request)
    {
        $data = $request->validate([
            'id_kamar' => 'required|integer|exists:kamar,id_kamar',
            'tanggal_mulai_sewa' => 'required|date|after_or_equal:today',
            'durasi_sewa' => 'required|integer|min:1|max:60',
            'catatan' => 'nullable|string|max:1000',
        ]);

        $user = $request->user();
        $kamar = Kamar::with('kos')->findOrFail($data['id_kamar']);

        if ($kamar->status_ketersediaan !== 'tersedia') {
            return response()->json(['message' => 'Kamar tidak tersedia.'], 422);
        }

        $pemesanan = DB::transaction(function () use ($data, $kamar, $user) {
            $pemesanan = Pemesanan::create([
                'id_user' => $user->id_pengguna,
                'id_kamar' => $kamar->id_kamar,
                'tanggal_mulai_sewa' => $data['tanggal_mulai_sewa'],
                'durasi_sewa' => $data['durasi_sewa'],
                'total_harga' => $kamar->harga_per_bulan * $data['durasi_sewa'],
                'catatan' => $data['catatan'] ?? null,
                'status_pemesanan' => 'menunggu',
            ]);

            Notifikasi::kirim(
                (int) $kamar->kos->id_admin,
                $pemesanan->id_pemesanan,
                'Pengajuan pemesanan baru',
                "{$user->nama_lengkap} mengajukan kamar {$kamar->nomor_kamar} ({$kamar->kos->nama_kos}) "
                . "selama {$data['durasi_sewa']} bulan mulai {$data['tanggal_mulai_sewa']}."
            );

            return $pemesanan;
        });

        return response()->json($pemesanan->load(self::WITH), 201);
    }

    /** Fitur 9 & 10: Admin menerima -> status kamar otomatis 'terisi' + notifikasi ke User. */
    public function terima(Request $request, Pemesanan $pemesanan)
    {
        $pemesanan->load('kamar.kos');
        $this->ensureAdminOwns($request, $pemesanan);

        if ($pemesanan->status_pemesanan !== 'menunggu') {
            return response()->json(['message' => 'Pemesanan ini sudah diproses.'], 422);
        }

        return DB::transaction(function () use ($pemesanan) {
            $kamar = Kamar::whereKey($pemesanan->id_kamar)->lockForUpdate()->first();
            if ($kamar->status_ketersediaan !== 'tersedia') {
                return response()->json(['message' => 'Kamar sudah tidak tersedia.'], 422);
            }

            $pemesanan->update(['status_pemesanan' => 'diterima', 'tanggal_diproses' => now()]);
            $kamar->update(['status_ketersediaan' => 'terisi']);

            Notifikasi::kirim(
                (int) $pemesanan->id_user,
                $pemesanan->id_pemesanan,
                'Pemesanan diterima',
                "Pemesanan kamar {$kamar->nomor_kamar} di {$pemesanan->kamar->kos->nama_kos} telah diterima."
            );

            return $pemesanan->load(self::WITH);
        });
    }

    /** Fitur 9: Admin menolak dengan alasan -> notifikasi ke User. */
    public function tolak(Request $request, Pemesanan $pemesanan)
    {
        $pemesanan->load('kamar.kos');
        $this->ensureAdminOwns($request, $pemesanan);
        $data = $request->validate(['alasan_penolakan' => 'required|string|max:1000']);

        if ($pemesanan->status_pemesanan !== 'menunggu') {
            return response()->json(['message' => 'Pemesanan ini sudah diproses.'], 422);
        }

        DB::transaction(function () use ($pemesanan, $data) {
            $pemesanan->update([
                'status_pemesanan' => 'ditolak',
                'alasan_penolakan' => $data['alasan_penolakan'],
                'tanggal_diproses' => now(),
            ]);

            Notifikasi::kirim(
                (int) $pemesanan->id_user,
                $pemesanan->id_pemesanan,
                'Pemesanan ditolak',
                "Pemesanan kamar {$pemesanan->kamar->nomor_kamar} di {$pemesanan->kamar->kos->nama_kos} ditolak. "
                . "Alasan: {$data['alasan_penolakan']}"
            );
        });

        return $pemesanan->load(self::WITH);
    }

    private function ensureAdminOwns(Request $request, Pemesanan $pemesanan): void
    {
        if ((int) $pemesanan->kamar->kos->id_admin !== (int) $request->user()->id_pengguna) {
            abort(403, 'Pemesanan ini bukan untuk kos milik Anda.');
        }
    }

    private function ensureAccess(Request $request, Pemesanan $pemesanan): void
    {
        $user = $request->user();
        $ok = $user->isAdmin()
            ? (int) $pemesanan->kamar->kos->id_admin === (int) $user->id_pengguna
            : (int) $pemesanan->id_user === (int) $user->id_pengguna;
        if (!$ok) {
            abort(403, 'Anda tidak berhak melihat pemesanan ini.');
        }
    }
}
