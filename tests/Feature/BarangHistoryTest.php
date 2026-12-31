<?php

namespace Tests\Feature;

use App\Models\Barang;
use App\Models\HistoryAktivitas;
use App\Models\Kategori;
use App\Models\User;
use App\Services\ActivityLogService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class BarangHistoryTest extends TestCase
{
    use RefreshDatabase;

    public function test_history_reads_future_lowercase_and_existing_uppercase_target_types(): void
    {
        $category = Kategori::create(['nama_kategori' => 'Kategori Riwayat']);
        $barang = Barang::create([
            'kategori_id' => $category->id,
            'nama_barang' => 'Barang Riwayat',
            'tahun_pembelian' => 2020,
            'kode_barang' => 'KB-RIWAYAT-001',
            'jumlah_barang' => 1,
            'harga_beli' => 1000,
            'kondisi_barang' => 'Baik',
            'lokasi_ruangan' => 'Ruang Riwayat',
        ]);
        $user = User::factory()->create([
            'name' => 'Pengguna Riwayat',
            'username' => 'pengguna-riwayat',
            'email' => 'pengguna-riwayat@example.test',
            'role' => 'user',
        ]);

        app(ActivityLogService::class)->log(
            $user,
            'edit',
            'Barang diperbarui',
            $barang
        );
        HistoryAktivitas::create([
            'user_id' => $user->id,
            'aktivitas' => 'edit',
            'target_type' => 'Barang',
            'target_id' => $barang->id,
            'deskripsi' => 'Riwayat lama',
            'role' => 'user',
        ]);

        $this->assertDatabaseHas('history_aktivitas', [
            'target_id' => $barang->id,
            'target_type' => 'barang',
        ]);
        $this->assertDatabaseHas('history_aktivitas', [
            'target_id' => $barang->id,
            'target_type' => 'Barang',
        ]);

        $history = $barang->history()->get();
        $this->assertCount(2, $history);
        $this->assertEqualsCanonicalizing(
            ['barang', 'Barang'],
            $history->pluck('target_type')->all()
        );
    }
}
