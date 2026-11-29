<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\KategoriKamar;
use Illuminate\Http\Request;

class KategoriController extends Controller
{
    public function index()
    {
        return KategoriKamar::with('tipe')->orderBy('nama_kategori')->get();
    }

    public function store(Request $request)
    {
        $data = $request->validate([
            'nama_kategori' => 'required|string|max:50',
            'deskripsi' => 'nullable|string',
        ]);
        return response()->json(KategoriKamar::create($data), 201);
    }

    public function update(Request $request, KategoriKamar $kategori)
    {
        $data = $request->validate([
            'nama_kategori' => 'required|string|max:50',
            'deskripsi' => 'nullable|string',
        ]);
        $kategori->update($data);
        return $kategori;
    }

    public function destroy(KategoriKamar $kategori)
    {
        if ($kategori->tipe()->exists()) {
            return response()->json(['message' => 'Kategori masih memiliki tipe kamar, hapus tipenya terlebih dahulu.'], 422);
        }
        $kategori->delete();
        return response()->json(['message' => 'Kategori dihapus.']);
    }
}
