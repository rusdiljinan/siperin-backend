<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PublicRegistrationTest extends TestCase
{
    use RefreshDatabase;

    public function test_public_registration_without_role_creates_user(): void
    {
        $this->postJson('/api/register', [
            'name' => 'Pengguna Publik',
            'username' => 'pengguna-publik',
            'email' => 'pengguna-publik@example.test',
            'password' => 'Siperin123',
            'password_confirmation' => 'Siperin123',
        ])
            ->assertCreated()
            ->assertJsonPath('user.role', 'user');

        $this->assertDatabaseHas('users', [
            'username' => 'pengguna-publik',
            'role' => 'user',
        ]);
    }

    public function test_public_registration_rejects_admin_role(): void
    {
        $this->postJson('/api/register', [
            'name' => 'Admin Publik',
            'username' => 'admin-publik',
            'email' => 'admin-publik@example.test',
            'password' => 'Siperin123',
            'password_confirmation' => 'Siperin123',
            'role' => 'admin',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['role']);

        $this->assertDatabaseMissing('users', [
            'username' => 'admin-publik',
        ]);
    }

    public function test_public_registration_accepts_user_role(): void
    {
        $this->postJson('/api/register', [
            'name' => 'Pengguna Role',
            'username' => 'pengguna-role',
            'email' => 'pengguna-role@example.test',
            'password' => 'Siperin123',
            'password_confirmation' => 'Siperin123',
            'role' => 'user',
        ])
            ->assertCreated()
            ->assertJsonPath('user.role', 'user');

        $this->assertSame('user', User::where('username', 'pengguna-role')->firstOrFail()->role->value);
    }
}
