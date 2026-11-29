<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\DashboardController;
use App\Http\Controllers\Api\FasilitasController;
use App\Http\Controllers\Api\KamarController;
use App\Http\Controllers\Api\KategoriController;
use App\Http\Controllers\Api\NotifikasiController;
use App\Http\Controllers\Api\PemesananController;
use App\Http\Controllers\Api\TipeController;
use Illuminate\Support\Facades\Route;

// Fitur 1: Registrasi (User) dan Login (User & Admin)
Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);

Route::middleware('auth:sanctum')->group(function () {
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::get('/me', [AuthController::class, 'me']);

    // Fitur 2: Dashboard informasi kos
    Route::get('/dashboard', [DashboardController::class, 'index']);

    // Fitur 3 (lihat), 4, 5, 6: kategori/tipe, daftar kamar, pencarian & filter, detail fasilitas
    Route::get('/kategori', [KategoriController::class, 'index']);
    Route::get('/fasilitas', [FasilitasController::class, 'index']);
    Route::get('/kamar', [KamarController::class, 'index']);
    Route::get('/kamar/{kamar}', [KamarController::class, 'show']);

    // Fitur 11 & 12: notifikasi dan riwayat pemesanan (User & Admin)
    Route::get('/notifikasi', [NotifikasiController::class, 'index']);
    Route::get('/pemesanan', [PemesananController::class, 'index']);
    Route::get('/pemesanan/{pemesanan}', [PemesananController::class, 'show']);

    // Fitur 7: pengajuan pemesanan (User)
    Route::post('/pemesanan', [PemesananController::class, 'store'])->middleware('role:user');

    // Fitur 3 (kelola), 8, 9, 10: khusus Admin
    Route::middleware('role:admin')->group(function () {
        Route::get('/kos-saya', [DashboardController::class, 'kosSaya']);

        Route::post('/kategori', [KategoriController::class, 'store']);
        Route::put('/kategori/{kategori}', [KategoriController::class, 'update']);
        Route::delete('/kategori/{kategori}', [KategoriController::class, 'destroy']);

        Route::post('/tipe', [TipeController::class, 'store']);
        Route::put('/tipe/{tipe}', [TipeController::class, 'update']);
        Route::delete('/tipe/{tipe}', [TipeController::class, 'destroy']);

        Route::post('/kamar', [KamarController::class, 'store']);
        Route::put('/kamar/{kamar}', [KamarController::class, 'update']);
        Route::patch('/kamar/{kamar}/status', [KamarController::class, 'updateStatus']);
        Route::delete('/kamar/{kamar}', [KamarController::class, 'destroy']);
        Route::delete('/foto/{foto}', [KamarController::class, 'destroyFoto']);

        Route::post('/pemesanan/{pemesanan}/terima', [PemesananController::class, 'terima']);
        Route::post('/pemesanan/{pemesanan}/tolak', [PemesananController::class, 'tolak']);
    });
});
