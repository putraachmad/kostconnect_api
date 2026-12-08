<?php

namespace Tests\Feature;

use App\Models\FotoKamar;
use App\Models\Kos;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class MediaCorsTest extends TestCase
{
    public function test_public_media_is_served_with_cors_headers(): void
    {
        $this->assertStringEndsWith('/media/kamar/test.jpg', (new FotoKamar([
            'nama_file' => 'kamar/test.jpg',
        ]))->url);
        $this->assertStringEndsWith('/media/kamar/test.jpg', (new Kos([
            'foto_kos' => 'kamar/test.jpg',
        ]))->foto_url);

        Storage::fake('public');
        Storage::disk('public')->put('kamar/test.jpg', 'photo');

        $this->withHeader('Origin', 'http://localhost:52374')
            ->get('/media/kamar/test.jpg')
            ->assertOk()
            ->assertHeader('Access-Control-Allow-Origin', '*');
    }
}
