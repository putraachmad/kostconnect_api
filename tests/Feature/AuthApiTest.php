<?php

namespace Tests\Feature;

use App\Models\Pengguna;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AuthApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_user_can_log_in_and_use_the_returned_token(): void
    {
        Pengguna::create([
            'nama_lengkap' => 'Test User',
            'email' => 'test@example.com',
            'password' => 'secret123',
            'no_telepon' => '081234567890',
            'peran' => 'user',
        ]);

        $response = $this->postJson('/api/login', [
            'email' => 'test@example.com',
            'password' => 'secret123',
        ]);

        $response->assertOk()
            ->assertJsonStructure(['token', 'user' => ['id_pengguna', 'nama_lengkap', 'email', 'peran']]);

        $this->withToken($response->json('token'))
            ->getJson('/api/me')
            ->assertOk()
            ->assertJsonPath('email', 'test@example.com');
    }

    public function test_login_rejects_an_incorrect_password(): void
    {
        Pengguna::create([
            'nama_lengkap' => 'Test User',
            'email' => 'test@example.com',
            'password' => 'secret123',
            'no_telepon' => '081234567890',
            'peran' => 'user',
        ]);

        $this->postJson('/api/login', [
            'email' => 'test@example.com',
            'password' => 'wrong-password',
        ])->assertUnauthorized()
            ->assertJsonPath('message', 'Email atau password salah.');
    }

    public function test_login_requires_an_email_and_password(): void
    {
        $this->postJson('/api/login', [])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['email', 'password']);
    }

    public function test_login_endpoint_rejects_get_requests(): void
    {
        $this->getJson('/api/login')->assertMethodNotAllowed();
    }
}
