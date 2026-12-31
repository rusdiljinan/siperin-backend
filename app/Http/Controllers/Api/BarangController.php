<?php

namespace App\Http\Controllers\Api;

use App\Exports\BarangExport;
use App\Http\Controllers\Controller;
use App\Http\Requests\Barang\StoreBarangRequest;
use App\Http\Requests\Barang\UpdateBarangRequest;
use App\Http\Resources\AktivitasResource;
use App\Http\Resources\BarangResource;
use App\Models\Barang;
use App\Models\Laporan;
use App\Repositories\BarangRepository;
use App\Services\ActivityLogService;
use App\Services\BarangClassificationService;
use App\Services\InventoryRuleBasedService;
use App\Services\NotificationService;
use App\Traits\ApiResponse;
use Barryvdh\DomPDF\Facade\Pdf;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Maatwebsite\Excel\Facades\Excel;

class BarangController extends Controller
{
    use ApiResponse;

    public function __construct(
        protected BarangRepository $barangRepo,
        protected BarangClassificationService $classification,
        protected ActivityLogService $activityLog,
        protected NotificationService $notification,
    ) {}

    public function index(Request $request): JsonResponse
    {
        $paginated = $this->barangRepo->paginate($request->all(), (int) $request->get('per_page', 10));

        return $this->listSuccess(
            BarangResource::collection($paginated->items()),
            [
                'current_page' => $paginated->currentPage(),
                'last_page' => $paginated->lastPage(),
                'per_page' => $paginated->perPage(),
                'total' => $paginated->total(),
            ],
            'Data barang berhasil diambil'
        );
    }

    public function store(StoreBarangRequest $request): JsonResponse
    {
        $storedPhotoPath = null;
        $storedPhoto2Path = null;
        $photoReferenceSaved = false;

        try {
            $data = $request->validated();
            // keep score fields if present; remove form-only keys
            unset($data['foto'], $data['foto_2'], $data['nama'], $data['kode'], $data['jumlah'], $data['kondisi'], $data['ruangan'], $data['kategori'], $data['total_score']);

            // If RBS scores are provided, evaluate and attach result
            $scoreKeys = [
                'kelengkapan_score',
                'fungsional_score',
                'fisik_score',
                'usia_score',
                'perawatan_score',
                'keamanan_score',
            ];

            $hasScores = false;
            foreach ($scoreKeys as $k) {
                if ($request->filled($k)) {
                    $hasScores = true;
                    break;
                }
            }

            if ($hasScores) {
                $scores = [];
                foreach ($scoreKeys as $k) {
                    $scores[$k] = (int) $request->input($k, 0);
                }
                $rbs = new InventoryRuleBasedService;
                $result = $rbs->evaluate($scores);

                // attach scores and total to data
                foreach ($scores as $k => $v) {
                    $data[$k] = $v;
                }
                $data['total_score'] = $result['total_score'];
                $data['kondisi_barang'] = $result['condition'];
            }

            $data['created_by'] = Auth::id();
            $data['updated_by'] = Auth::id();
            $data['status'] = $data['status'] ?? 'Aktif';

            if ($request->hasFile('foto')) {
                $storedPhotoPath = $request->file('foto')->store('barang', 'public');
                if (! $storedPhotoPath) {
                    throw new \RuntimeException('Foto inventaris gagal disimpan.');
                }
                $data['foto_barang'] = $storedPhotoPath;
                $data['foto_blob'] = null;
                $data['foto_mime'] = null;
            }
            if ($request->hasFile('foto_2')) {
                $storedPhoto2Path = $request->file('foto_2')->store('barang', 'public');
                if (! $storedPhoto2Path) {
                    throw new \RuntimeException('Foto kedua inventaris gagal disimpan.');
                }
                $data['foto_barang_2'] = $storedPhoto2Path;
            }

            $barang = $this->barangRepo->create($data);
            $photoReferenceSaved = true;
            $this->classification->apply($barang)->save();

            if ($barang->kondisi_barang === 'Rusak') {
                $this->notification->notifyBarangRusak($barang);
            }
            $this->notification->notifyStokMenipis($barang);

            $user = Auth::user();
            $this->activityLog->log(
                $user,
                'tambah',
                "Inventaris {$barang->nama_barang} ditambahkan oleh {$user->name}",
                $barang
            );
            if ($request->hasFile('foto')) {
                $this->activityLog->log(
                    $user,
                    'upload',
                    "Foto inventaris {$barang->nama_barang} diunggah oleh {$user->name}",
                    $barang
                );
            }

            return $this->success(new BarangResource($barang->load('kategori')), 'Barang berhasil disimpan', 201);
        } catch (\Throwable $e) {
            foreach ([$storedPhotoPath, $storedPhoto2Path] as $unusedPhotoPath) {
                if (
                    $unusedPhotoPath
                    && ! $photoReferenceSaved
                    && ! Storage::disk('public')->delete($unusedPhotoPath)
                    && Storage::disk('public')->exists($unusedPhotoPath)
                ) {
                    Log::warning('Gagal membersihkan foto inventaris yang tidak terpakai.', [
                        'path' => $unusedPhotoPath,
                    ]);
                }
            }
            Log::error('Gagal menyimpan inventaris baru.', ['exception' => $e]);

            return $this->error('Gagal menyimpan barang ke database. Silakan coba kembali.', 500);
        }
    }

    public function show(int $id): JsonResponse
    {
        $barang = $this->barangRepo->find($id);

        if (! $barang) {
            return $this->error('Barang tidak ditemukan', 404);
        }

        return $this->success(new BarangResource($barang), 'Detail barang berhasil diambil');
    }

    public function foto(int $id)
    {
        $barang = Barang::query()
            ->select(['id', 'foto_blob', 'foto_mime', 'foto_barang'])
            ->find($id);

        if (! $barang) {
            return $this->error('Barang tidak ditemukan', 404);
        }

        if ($barang->foto_barang && Storage::disk('public')->exists($barang->foto_barang)) {
            $contents = Storage::disk('public')->get($barang->foto_barang);
            $mime = (new \finfo(FILEINFO_MIME_TYPE))->buffer($contents);
            if (is_string($mime) && str_starts_with($mime, 'image/')) {
                return response($contents, 200, [
                    'Content-Type' => $mime,
                    'Cache-Control' => 'private, max-age=3600',
                    'X-Content-Type-Options' => 'nosniff',
                ]);
            }
        }

        if ($barang->foto_blob !== null && $barang->foto_blob !== '') {
            return response($barang->foto_blob, 200, [
                'Content-Type' => $barang->foto_mime ?: 'application/octet-stream',
                'Cache-Control' => 'private, max-age=3600',
                'X-Content-Type-Options' => 'nosniff',
            ]);
        }

        return $this->error('Foto barang tidak tersedia', 404);
    }

    public function foto2(int $id)
    {
        $barang = Barang::query()
            ->select(['id', 'foto_barang_2'])
            ->find($id);

        if (! $barang || ! $barang->foto_barang_2) {
            return $this->error('Foto kedua barang tidak tersedia', 404);
        }

        $disk = Storage::disk('public');
        if (! $disk->exists($barang->foto_barang_2)) {
            return $this->error('Foto kedua barang tidak tersedia', 404);
        }

        $contents = $disk->get($barang->foto_barang_2);
        $mime = (new \finfo(FILEINFO_MIME_TYPE))->buffer($contents);
        if (! is_string($mime) || ! str_starts_with($mime, 'image/')) {
            return $this->error('Foto kedua barang tidak valid', 404);
        }

        return response($contents, 200, [
            'Content-Type' => $mime,
            'Cache-Control' => 'private, max-age=3600',
            'X-Content-Type-Options' => 'nosniff',
        ]);
    }

    public function update(UpdateBarangRequest $request, int $id): JsonResponse
    {
        $barang = $this->barangRepo->find($id);

        if (! $barang) {
            return $this->error('Barang tidak ditemukan', 404);
        }

        $newFotoPath = null;
        $newFoto2Path = null;
        $photoReferenceUpdated = false;

        try {
            $kondisiLama = $barang->kondisi_barang;
            $data = $request->validated();
            unset(
                $data['foto'],
                $data['foto_2'],
                $data['remove_foto'],
                $data['remove_foto_2'],
                $data['nama'],
                $data['kode'],
                $data['jumlah'],
                $data['kondisi'],
                $data['ruangan'],
                $data['kategori'],
                $data['total_score']
            );

            // If RBS scores are provided on update, evaluate and attach
            $scoreKeys = [
                'kelengkapan_score',
                'fungsional_score',
                'fisik_score',
                'usia_score',
                'perawatan_score',
                'keamanan_score',
            ];

            $hasScores = false;
            foreach ($scoreKeys as $k) {
                if ($request->filled($k)) {
                    $hasScores = true;
                    break;
                }
            }

            if ($hasScores) {
                $scores = [];
                foreach ($scoreKeys as $k) {
                    $scores[$k] = (int) $request->input($k, 0);
                }
                $rbs = new InventoryRuleBasedService;
                $result = $rbs->evaluate($scores);

                foreach ($scores as $k => $v) {
                    $data[$k] = $v;
                }
                $data['total_score'] = $result['total_score'];
                $data['kondisi_barang'] = $result['condition'];
            }

            $data['updated_by'] = Auth::id();

            $oldFotoPath = $barang->foto_barang;
            $oldFoto2Path = $barang->foto_barang_2;

            if ($request->boolean('remove_foto')) {
                $data['foto_barang'] = null;
                $data['foto_blob'] = null;
                $data['foto_mime'] = null;
            } elseif ($request->hasFile('foto')) {
                $foto = $request->file('foto');
                $newFotoPath = $foto->store('barang', 'public');
                if (! $newFotoPath) {
                    throw new \RuntimeException('Foto inventaris gagal disimpan.');
                }
                $data['foto_barang'] = $newFotoPath;
                $data['foto_blob'] = null;
                $data['foto_mime'] = null;
            }
            if ($request->boolean('remove_foto_2')) {
                $data['foto_barang_2'] = null;
            } elseif ($request->hasFile('foto_2')) {
                $newFoto2Path = $request->file('foto_2')->store('barang', 'public');
                if (! $newFoto2Path) {
                    throw new \RuntimeException('Foto kedua inventaris gagal disimpan.');
                }
                $data['foto_barang_2'] = $newFoto2Path;
            }

            $barang = $this->barangRepo->update($barang, $data);
            $photoReferenceUpdated =
                $request->hasFile('foto')
                || $request->boolean('remove_foto')
                || $request->hasFile('foto_2')
                || $request->boolean('remove_foto_2');

            if (
                $photoReferenceUpdated
                && $oldFotoPath
                && $oldFotoPath !== $barang->foto_barang
                && ! Barang::query()
                    ->where('foto_barang', $oldFotoPath)
                    ->where('id', '<>', $barang->id)
                    ->exists()
            ) {
                if (
                    ! Storage::disk('public')->delete($oldFotoPath)
                    && Storage::disk('public')->exists($oldFotoPath)
                ) {
                    Log::warning('Foto inventaris lama tidak dapat dihapus dari storage.', [
                        'barang_id' => $barang->id,
                        'path' => $oldFotoPath,
                    ]);
                }
            }
            if (
                $photoReferenceUpdated
                && $oldFoto2Path
                && $oldFoto2Path !== $barang->foto_barang_2
                && ! Barang::query()
                    ->where('foto_barang_2', $oldFoto2Path)
                    ->exists()
            ) {
                Storage::disk('public')->delete($oldFoto2Path);
            }
            $this->classification->apply($barang)->save();

            if ($barang->kondisi_barang === 'Rusak') {
                $this->notification->notifyBarangRusak($barang);
            }
            $this->notification->notifyStokMenipis($barang);

            $user = Auth::user();
            $this->activityLog->log(
                $user,
                'edit',
                "Inventaris {$barang->nama_barang} diperbarui oleh {$user->name}",
                $barang
            );
            if ($request->hasFile('foto')) {
                $this->activityLog->log(
                    $user,
                    'upload',
                    "Foto inventaris {$barang->nama_barang} diperbarui oleh {$user->name}",
                    $barang
                );
            }
            if ($kondisiLama !== $barang->kondisi_barang) {
                $this->activityLog->log(
                    $user,
                    'ubah_kondisi',
                    "Kondisi {$barang->nama_barang} diubah dari {$kondisiLama} menjadi {$barang->kondisi_barang}",
                    $barang
                );
            }

            return $this->success(new BarangResource($barang), 'Barang berhasil diperbarui');
        } catch (\Throwable $e) {
            foreach ([$newFotoPath, $newFoto2Path] as $unusedPhotoPath) {
                if (
                    $unusedPhotoPath
                    && ! $photoReferenceUpdated
                    && ! Storage::disk('public')->delete($unusedPhotoPath)
                    && Storage::disk('public')->exists($unusedPhotoPath)
                ) {
                    Log::warning('Gagal membersihkan foto inventaris yang tidak terpakai.', [
                        'barang_id' => $id,
                        'path' => $unusedPhotoPath,
                    ]);
                }
            }
            Log::error('Gagal memperbarui inventaris.', [
                'barang_id' => $id,
                'exception' => $e,
            ]);

            return $this->error('Gagal memperbarui barang di database. Silakan coba kembali.', 500);
        }
    }

    public function destroy(int $id): JsonResponse
    {
        $barang = $this->barangRepo->find($id);

        if (! $barang) {
            return $this->error('Barang tidak ditemukan', 404);
        }

        $user = Auth::user();
        $nama = $barang->nama_barang;

        $fotoPath = $barang->foto_barang;
        $foto2Path = $barang->foto_barang_2;

        try {
            DB::transaction(function () use ($barang, $user, $nama): void {
                $this->barangRepo->delete($barang);
                $this->activityLog->log($user, 'hapus', "Inventaris {$nama} dihapus permanen oleh {$user->name}");
            });
        } catch (\Throwable $e) {
            Log::error('Gagal menghapus inventaris.', [
                'barang_id' => $id,
                'exception' => $e,
            ]);

            return $this->error('Gagal menghapus barang dari database. Silakan coba kembali.', 500);
        }

        if (
            $fotoPath
            && ! Barang::query()->where('foto_barang', $fotoPath)->exists()
            && ! Storage::disk('public')->delete($fotoPath)
            && Storage::disk('public')->exists($fotoPath)
        ) {
            Log::warning('Foto inventaris tidak dapat dihapus dari storage.', [
                'barang_id' => $id,
                'path' => $fotoPath,
            ]);
        }
        if (
            $foto2Path
            && ! Barang::query()->where('foto_barang_2', $foto2Path)->exists()
        ) {
            Storage::disk('public')->delete($foto2Path);
        }

        return $this->success(null, 'Barang berhasil dihapus dari database');
    }

    public function bulkDestroy(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'ids' => ['required', 'array', 'min:1', 'max:500'],
            'ids.*' => ['required', 'integer', 'distinct', 'exists:barang,id'],
        ]);

        $barangs = Barang::query()->whereIn('id', $validated['ids'])->get();
        if ($barangs->count() !== count($validated['ids'])) {
            return $this->error('Satu atau beberapa barang tidak ditemukan', 404);
        }

        $user = Auth::user();
        $deleted = $barangs->map(fn (Barang $barang) => [
            'id' => $barang->id,
            'nama' => $barang->nama_barang,
            'foto' => $barang->foto_barang,
            'foto2' => $barang->foto_barang_2,
        ])->all();

        DB::transaction(function () use ($barangs, $user): void {
            foreach ($barangs as $barang) {
                $barang->forceDelete();
                $this->activityLog->log(
                    $user,
                    'hapus',
                    "Inventaris {$barang->nama_barang} dihapus permanen oleh {$user->name}"
                );
            }
        });

        foreach ($deleted as $item) {
            if (
                $item['foto']
                && ! Barang::query()->where('foto_barang', $item['foto'])->exists()
                && ! Storage::disk('public')->delete($item['foto'])
                && Storage::disk('public')->exists($item['foto'])
            ) {
                Log::warning('Foto inventaris tidak dapat dihapus dari storage.', [
                    'barang_id' => $item['id'],
                    'path' => $item['foto'],
                ]);
            }
            if (
                $item['foto2']
                && ! Barang::query()->where('foto_barang_2', $item['foto2'])->exists()
            ) {
                Storage::disk('public')->delete($item['foto2']);
            }
        }

        return $this->success(null, count($deleted).' barang berhasil dihapus dari database');
    }

    public function history(int $id): JsonResponse
    {
        $barang = Barang::find($id);

        if (! $barang) {
            return $this->error('Barang tidak ditemukan', 404);
        }

        $history = $barang->history()->with('user')->get();

        return $this->success(AktivitasResource::collection($history), 'Riwayat barang berhasil diambil');
    }

    public function verify(int $id): JsonResponse
    {
        $barang = $this->barangRepo->find($id);

        if (! $barang) {
            return $this->error('Barang tidak ditemukan', 404);
        }

        $user = Auth::user();
        $this->activityLog->log(
            $user,
            'verifikasi',
            "Verifikasi perbaikan inventaris {$barang->nama_barang} oleh {$user->name}",
            $barang
        );

        return $this->success(new BarangResource($barang), 'Barang berhasil diverifikasi');
    }

    public function export(string $format, Request $request): mixed
    {
        $filters = $request->all();
        $barang = $this->barangRepo->query($filters)->get();
        $user = $request->user();
        $judul = 'Inventaris SIPERIN - '.now()->format('d M Y');

        if ($format === 'pdf') {
            $pdf = Pdf::loadView('exports.laporan-pdf', [
                'barang' => $barang,
                'judul' => $judul,
                'filters' => $filters,
            ]);

            $path = 'laporan/inventaris-'.time().'.pdf';
            $pdf->save(storage_path('app/public/'.$path));

            Laporan::create([
                'user_id' => $user->id,
                'judul' => $judul,
                'periode_mulai' => $request->tanggal_mulai,
                'periode_akhir' => $request->tanggal_akhir,
                'filter_json' => $filters,
                'file_path' => $path,
                'tipe' => 'pdf',
            ]);

            $this->activityLog->log($user, 'export_pdf', "Export PDF inventaris ({$barang->count()} item) oleh {$user->name}");

            return $pdf->download('inventaris-siperin.pdf');
        }

        if ($format === 'excel') {
            $filename = 'inventaris-siperin-'.time().'.xlsx';

            Laporan::create([
                'user_id' => $user->id,
                'judul' => $judul,
                'periode_mulai' => $request->tanggal_mulai,
                'periode_akhir' => $request->tanggal_akhir,
                'filter_json' => $filters,
                'file_path' => 'laporan/'.$filename,
                'tipe' => 'excel',
            ]);

            $this->activityLog->log($user, 'export_excel', "Export Excel inventaris ({$barang->count()} item) oleh {$user->name}");

            return Excel::download(new BarangExport($barang), $filename);
        }

        return $this->error('Format export tidak didukung', 422);
    }

}
