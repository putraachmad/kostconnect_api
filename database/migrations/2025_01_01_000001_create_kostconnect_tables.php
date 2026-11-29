<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Skema database kostconnect (10 tabel) sesuai dokumen Perancangan Sistem dan Database.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('pengguna', function (Blueprint $t) {
            $t->increments('id_pengguna');
            $t->string('nama_lengkap', 100);
            $t->string('email', 100)->unique();
            $t->string('password', 255);
            $t->string('no_telepon', 15);
            $t->enum('peran', ['user', 'admin'])->default('user');
            $t->dateTime('created_at')->nullable();
        });

        Schema::create('kos', function (Blueprint $t) {
            $t->increments('id_kos');
            $t->unsignedInteger('id_admin');
            $t->string('nama_kos', 100);
            $t->text('alamat');
            $t->string('kota', 50);
            $t->enum('jenis_kos', ['putra', 'putri', 'campur']);
            $t->text('deskripsi')->nullable();
            $t->string('foto_kos', 255)->nullable();
            $t->dateTime('created_at')->nullable();
            $t->foreign('id_admin')->references('id_pengguna')->on('pengguna')->restrictOnDelete();
        });

        Schema::create('kategori_kamar', function (Blueprint $t) {
            $t->increments('id_kategori');
            $t->string('nama_kategori', 50);
            $t->text('deskripsi')->nullable();
        });

        Schema::create('tipe_kamar', function (Blueprint $t) {
            $t->increments('id_tipe');
            $t->unsignedInteger('id_kategori');
            $t->string('nama_tipe', 50);
            $t->string('ukuran', 20)->nullable();
            $t->text('deskripsi')->nullable();
            $t->foreign('id_kategori')->references('id_kategori')->on('kategori_kamar')->restrictOnDelete();
        });

        Schema::create('kamar', function (Blueprint $t) {
            $t->increments('id_kamar');
            $t->unsignedInteger('id_kos');
            $t->unsignedInteger('id_tipe');
            $t->string('nomor_kamar', 10);
            $t->decimal('harga_per_bulan', 12, 2);
            $t->text('deskripsi')->nullable();
            $t->enum('status_ketersediaan', ['tersedia', 'terisi', 'perawatan'])->default('tersedia');
            $t->dateTime('created_at')->nullable();
            $t->dateTime('updated_at')->nullable();
            $t->unique(['id_kos', 'nomor_kamar']);
            $t->foreign('id_kos')->references('id_kos')->on('kos')->restrictOnDelete();
            $t->foreign('id_tipe')->references('id_tipe')->on('tipe_kamar')->restrictOnDelete();
        });

        Schema::create('foto_kamar', function (Blueprint $t) {
            $t->increments('id_foto');
            $t->unsignedInteger('id_kamar');
            $t->string('nama_file', 255);
            $t->boolean('is_utama')->default(false); // TINYINT(1)
            $t->foreign('id_kamar')->references('id_kamar')->on('kamar')->cascadeOnDelete();
        });

        Schema::create('fasilitas', function (Blueprint $t) {
            $t->increments('id_fasilitas');
            $t->string('nama_fasilitas', 50);
        });

        Schema::create('kamar_fasilitas', function (Blueprint $t) {
            $t->unsignedInteger('id_kamar');
            $t->unsignedInteger('id_fasilitas');
            $t->primary(['id_kamar', 'id_fasilitas']);
            $t->foreign('id_kamar')->references('id_kamar')->on('kamar')->cascadeOnDelete();
            $t->foreign('id_fasilitas')->references('id_fasilitas')->on('fasilitas')->restrictOnDelete();
        });

        Schema::create('pemesanan', function (Blueprint $t) {
            $t->increments('id_pemesanan');
            $t->unsignedInteger('id_user');
            $t->unsignedInteger('id_kamar');
            $t->dateTime('tanggal_pemesanan')->nullable();
            $t->date('tanggal_mulai_sewa');
            $t->integer('durasi_sewa');
            $t->decimal('total_harga', 12, 2);
            $t->text('catatan')->nullable();
            $t->enum('status_pemesanan', ['menunggu', 'diterima', 'ditolak'])->default('menunggu');
            $t->text('alasan_penolakan')->nullable();
            $t->dateTime('tanggal_diproses')->nullable();
            $t->foreign('id_user')->references('id_pengguna')->on('pengguna')->restrictOnDelete();
            $t->foreign('id_kamar')->references('id_kamar')->on('kamar')->restrictOnDelete();
        });

        Schema::create('notifikasi', function (Blueprint $t) {
            $t->increments('id_notifikasi');
            $t->unsignedInteger('id_pengguna');
            $t->unsignedInteger('id_pemesanan');
            $t->string('judul', 100);
            $t->text('pesan');
            $t->enum('status_baca', ['belum', 'sudah'])->default('belum');
            $t->dateTime('tanggal_kirim')->nullable();
            $t->foreign('id_pengguna')->references('id_pengguna')->on('pengguna')->restrictOnDelete();
            $t->foreign('id_pemesanan')->references('id_pemesanan')->on('pemesanan')->restrictOnDelete();
        });
    }

    public function down(): void
    {
        foreach (['notifikasi', 'pemesanan', 'kamar_fasilitas', 'fasilitas', 'foto_kamar', 'kamar',
                  'tipe_kamar', 'kategori_kamar', 'kos', 'pengguna'] as $tbl) {
            Schema::dropIfExists($tbl);
        }
    }
};
