<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\FotoKamar;
use App\Models\Kamar;
use Illuminate\Http\Request;
use Illuminate\Support\Arr;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;

class KamarController extends Controller
{
    private const WITH = ['kos:id_kos,id_admin,nama_kos,alamat,kota', 'tipe.kategori', 'foto', 'fasilitas'];

    /** Daftar kamar + pencarian dan filter (User); untuk Admin otomatis dibatasi ke kos miliknya. */
    public function index(Request $request)
    {
        $user = $request->user();
        $q = Kamar::with(self::WITH);

        if ($user->isAdmin()) {
            $q->whereHas('kos', fn ($k) => $k->where('id_admin', $user->id_pengguna));
        }
        if ($request->filled('q')) {
            $s = $request->query('q');
            $q->where(function ($w) use ($s) {
                $w->where('nomor_kamar', 'like', "%{$s}%")
                    ->orWhere('deskripsi', 'like', "%{$s}%")
                    ->orWhereHas('tipe', fn ($t) => $t->where('nama_tipe', 'like', "%{$s}%"))
                    ->orWhereHas('kos', fn ($k) => $k->where('nama_kos', 'like', "%{$s}%"));
            });
        }
        if ($request->filled('id_kos')) {
            $q->where('id_kos', $request->query('id_kos'));
        }
        if ($request->filled('id_kategori')) {
            $q->whereHas('tipe', fn ($t) => $t->where('id_kategori', $request->query('id_kategori')));
        }
        if ($request->filled('id_tipe')) {
            $q->where('id_tipe', $request->query('id_tipe'));
        }
        if ($request->filled('harga_min')) {
            $q->where('harga_per_bulan', '>=', (float) $request->query('harga_min'));
        }
        if ($request->filled('harga_max')) {
            $q->where('harga_per_bulan', '<=', (float) $request->query('harga_max'));
        }
        if ($request->filled('status')) {
            $q->where('status_ketersediaan', $request->query('status'));
        }

        return $q->orderBy('harga_per_bulan')->orderBy('nomor_kamar')->get();
    }

    public function show(Request $request, Kamar $kamar)
    {
        $kamar->load(self::WITH);
        $this->ensureAdminOwns($request, $kamar);
        return $kamar;
    }

    public function store(Request $request)
    {
        $data = $request->validate($this->rules($request));

        $kamar = DB::transaction(function () use ($data, $request) {
            $kamar = Kamar::create(Arr::only($data, [
                'id_kos', 'id_tipe', 'nomor_kamar', 'harga_per_bulan', 'deskripsi', 'status_ketersediaan',
            ]));
            $kamar->fasilitas()->sync($data['fasilitas'] ?? []);
            $this->simpanFoto($kamar, $request->file('foto', []));
            return $kamar;
        });

        return response()->json($kamar->load(self::WITH), 201);
    }

    public function update(Request $request, Kamar $kamar)
    {
        $kamar->load('kos');
        $this->ensureAdminOwns($request, $kamar);
        $data = $request->validate($this->rules($request, $kamar));

        DB::transaction(function () use ($kamar, $data, $request) {
            $kamar->update(Arr::only($data, [
                'id_kos', 'id_tipe', 'nomor_kamar', 'harga_per_bulan', 'deskripsi', 'status_ketersediaan',
            ]));
            $kamar->fasilitas()->sync($data['fasilitas'] ?? []);
            $this->simpanFoto($kamar, $request->file('foto', []));
        });

        return $kamar->fresh()->load(self::WITH);
    }

    /** Fitur 10: pengelolaan status ketersediaan kamar. */
    public function updateStatus(Request $request, Kamar $kamar)
    {
        $kamar->load('kos');
        $this->ensureAdminOwns($request, $kamar);
        $data = $request->validate(['status_ketersediaan' => 'required|in:tersedia,terisi,perawatan']);
        $kamar->update($data);
        return $kamar->load(self::WITH);
    }

    public function destroy(Request $request, Kamar $kamar)
    {
        $kamar->load(['kos', 'foto']);
        $this->ensureAdminOwns($request, $kamar);

        if ($kamar->pemesanan()->exists()) {
            return response()->json(['message' => 'Kamar memiliki riwayat pemesanan sehingga tidak dapat dihapus. Ubah statusnya menjadi perawatan.'], 422);
        }

        foreach ($kamar->foto as $foto) {
            Storage::disk('public')->delete($foto->nama_file);
        }
        $kamar->delete(); // foto_kamar & kamar_fasilitas ikut terhapus (ON DELETE CASCADE)

        return response()->json(['message' => 'Kamar dihapus.']);
    }

    public function destroyFoto(Request $request, FotoKamar $foto)
    {
        $kamar = $foto->kamar()->with('kos')->firstOrFail();
        $this->ensureAdminOwns($request, $kamar);

        Storage::disk('public')->delete($foto->nama_file);
        $wasMain = $foto->is_utama;
        $foto->delete();

        if ($wasMain) {
            $next = $kamar->foto()->first();
            $next?->update(['is_utama' => true]);
        }

        return response()->json(['message' => 'Foto dihapus.']);
    }

    // ---------------------------------------------------------------- helper

    private function rules(Request $request, ?Kamar $kamar = null): array
    {
        $user = $request->user();
        $idKos = $request->input('id_kos', $kamar?->id_kos);

        return [
            'id_kos' => ['required', 'integer', Rule::exists('kos', 'id_kos')->where('id_admin', $user->id_pengguna)],
            'id_tipe' => 'required|integer|exists:tipe_kamar,id_tipe',
            'nomor_kamar' => [
                'required', 'string', 'max:10',
                Rule::unique('kamar', 'nomor_kamar')->where('id_kos', $idKos)->ignore($kamar?->id_kamar, 'id_kamar'),
            ],
            'harga_per_bulan' => 'required|numeric|min:0',
            'deskripsi' => 'nullable|string',
            'status_ketersediaan' => 'nullable|in:tersedia,terisi,perawatan',
            'fasilitas' => 'nullable|array',
            'fasilitas.*' => 'integer|exists:fasilitas,id_fasilitas',
            'foto' => 'nullable|array',
            'foto.*' => 'image|max:4096',
        ];
    }

    private function simpanFoto(Kamar $kamar, array $files): void
    {
        foreach ($files as $file) {
            $path = $file->store('kamar', 'public');
            $sudahAdaUtama = $kamar->foto()->where('is_utama', true)->exists();
            $kamar->foto()->create(['nama_file' => $path, 'is_utama' => !$sudahAdaUtama]);
        }
    }

    private function ensureAdminOwns(Request $request, Kamar $kamar): void
    {
        $user = $request->user();
        if ($user->isAdmin() && (int) $kamar->kos->id_admin !== (int) $user->id_pengguna) {
            abort(403, 'Kamar ini bukan milik kos Anda.');
        }
    }
}
