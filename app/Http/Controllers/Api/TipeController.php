<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\TipeKamar;
use Illuminate\Http\Request;

class TipeController extends Controller
{
    private function rules(): array
    {
        return [
            'id_kategori' => 'required|integer|exists:kategori_kamar,id_kategori',
            'nama_tipe' => 'required|string|max:50',
            'ukuran' => 'nullable|string|max:20',
            'deskripsi' => 'nullable|string',
        ];
    }

    public function store(Request $request)
    {
        return response()->json(TipeKamar::create($request->validate($this->rules())), 201);
    }

    public function update(Request $request, TipeKamar $tipe)
    {
        $tipe->update($request->validate($this->rules()));
        return $tipe;
    }

    public function destroy(TipeKamar $tipe)
    {
        if ($tipe->kamar()->exists()) {
            return response()->json(['message' => 'Tipe masih dipakai oleh kamar, sehingga tidak dapat dihapus.'], 422);
        }
        $tipe->delete();
        return response()->json(['message' => 'Tipe dihapus.']);
    }
}
