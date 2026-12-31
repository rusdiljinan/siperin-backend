<?php

namespace Tests\Feature;

use App\Models\Barang;
use App\Models\Kategori;
use App\Models\User;
use App\Services\ActivityLogService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Mockery;
use RuntimeException;
use Tests\TestCase;

class BarangDeleteTest extends TestCase
{
    use RefreshDatabase;

    public function test_activity_log_failure_rolls_back_single_delete(): void
    {
        $category = Kategori::create(['nama_kategori' => 'Kategori Hapus']);
        $barang = Barang::create([
            'kategori_id' => $category->id,
            'nama_barang' => 'Barang Hapus',
            'tahun_pembelian' => 2020,
            'kode_barang' => 'KB-HAPUS-001',
            'jumlah_barang' => 1,
            'harga_beli' => 1000,
            'kondisi_barang' => 'Baik',
            'lokasi_ruangan' => 'Ruang Hapus',
        ]);
        $user = User::factory()->create([
            'name' => 'Admin Hapus',
            'username' => 'admin-hapus',
            'email' => 'admin-hapus@example.test',
            'role' => 'admin',
        ]);

        $activityLog = Mockery::mock(ActivityLogService::class);
        $activityLog->shouldReceive('log')
            ->once()
            ->andThrow(new RuntimeException('activity log failed'));
        $this->app->instance(ActivityLogService::class, $activityLog);

        $this->actingAs($user)
            ->deleteJson("/api/barang/{$barang->id}")
            ->assertStatus(500)
            ->assertJsonPath('success', false);

        $this->assertDatabaseHas('barang', [
            'id' => $barang->id,
            'kode_barang' => 'KB-HAPUS-001',
            'deleted_at' => null,
        ]);
    }
}
