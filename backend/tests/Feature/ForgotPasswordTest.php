<?php

namespace Tests\Feature;

use App\Mail\PasswordResetMail;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Tests\TestCase;

class ForgotPasswordTest extends TestCase
{
    use RefreshDatabase;

    public function test_existing_email_sends_hashed_reset_token_and_generic_response(): void
    {
        Mail::fake();
        $user = User::factory()->create([
            'name' => 'Pengguna Reset',
            'username' => 'pengguna-reset',
            'email' => 'pengguna-reset@example.test',
            'role' => 'user',
        ]);

        $this->postJson('/api/forgot-password', [
            'email' => $user->email,
        ])
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonMissingPath('data.reset_token')
            ->assertJsonMissingPath('reset_token');

        $rawToken = null;
        Mail::assertSent(PasswordResetMail::class, function (PasswordResetMail $mail) use ($user, &$rawToken): bool {
            $rawToken = $mail->token;

            return $mail->hasTo($user->email);
        });

        $this->assertNotEmpty($rawToken);
        $record = DB::table('password_reset_tokens')->where('email', $user->email)->first();
        $this->assertNotNull($record);
        $this->assertTrue(Hash::check($rawToken, $record->token));
    }

    public function test_nonexistent_email_returns_same_generic_response_without_mail(): void
    {
        Mail::fake();

        $this->postJson('/api/forgot-password', [
            'email' => 'tidak-ada@example.test',
        ])
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('message', 'Jika email terdaftar, instruksi reset password telah dikirim.')
            ->assertJsonMissingPath('data.reset_token')
            ->assertJsonMissingPath('reset_token');

        Mail::assertNothingSent();
        $this->assertDatabaseMissing('password_reset_tokens', [
            'email' => 'tidak-ada@example.test',
        ]);
    }
}
