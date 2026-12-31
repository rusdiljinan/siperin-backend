<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Kategori\StoreKategoriRequest;
use App\Http\Requests\Kategori\UpdateKategoriRequest;
use App\Http\Resources\KategoriResource;
use App\Models\Kategori;
use App\Repositories\KategoriRepository;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Storage;

class KategoriController extends Controller
{
    use ApiResponse;

    public function __construct(protected KategoriRepository $kategoriRepo) {}

    public function index(): JsonResponse
    {
        $defaultCategories = [
            ['nama_kategori' => 'Elektronik', 'deskripsi' => 'Perangkat elektronik kantor'],
            ['nama_kategori' => 'Furniture', 'deskripsi' => 'Meja, kursi, lemari'],
            ['nama_kategori' => 'Kendaraan', 'deskripsi' => 'Kendaraan dinas'],
            ['nama_kategori' => 'Alat Tulis', 'deskripsi' => 'ATK dan perlengkapan'],
            ['nama_kategori' => 'Lainnya', 'deskripsi' => 'Kategori lainnya'],
        ];

        foreach ($defaultCategories as $category) {
            Kategori::firstOrCreate(
                ['nama_kategori' => $category['nama_kategori']],
                ['deskripsi' => $category['deskripsi']]
            );
        }

        $kategori = $this->kategoriRepo->all()->loadCount('barang');

        return $this->success(KategoriResource::collection($kategori), 'Data kategori berhasil diambil');
    }

    public function store(StoreKategoriRequest $request): JsonResponse
    {
        $data = $request->validated();
        unset($data['foto'], $data['remove_foto']);

        if ($request->hasFile('foto')) {
            $data['foto_kategori'] = $request->file('foto')->store('kategori', 'public');
        }

        $kategori = $this->kategoriRepo->create($data);

        return $this->success(new KategoriResource($kategori), 'Kategori berhasil ditambahkan', 201);
    }

    public function show(int $id): JsonResponse
    {
        $kategori = $this->kategoriRepo->find($id);

        if (! $kategori) {
            return $this->error('Kategori tidak ditemukan', 404);
        }

        $kategori->loadCount('barang');

        return $this->success(new KategoriResource($kategori), 'Detail kategori berhasil diambil');
    }

    public function update(UpdateKategoriRequest $request, int $id): JsonResponse
    {
        $kategori = $this->kategoriRepo->find($id);

        if (! $kategori) {
            return $this->error('Kategori tidak ditemukan', 404);
        }

        $data = $request->validated();
        unset($data['foto'], $data['remove_foto']);

        $oldFotoPath = $kategori->foto_kategori;
        if ($request->boolean('remove_foto')) {
            $data['foto_kategori'] = null;
        } elseif ($request->hasFile('foto')) {
            $data['foto_kategori'] = $request->file('foto')->store('kategori', 'public');
        }

        $kategori = $this->kategoriRepo->update($kategori, $data);

        if (
            $oldFotoPath
            && $oldFotoPath !== $kategori->foto_kategori
            && ! Kategori::query()->where('foto_kategori', $oldFotoPath)->exists()
        ) {
            Storage::disk('public')->delete($oldFotoPath);
        }

        return $this->success(new KategoriResource($kategori), 'Kategori berhasil diperbarui');
    }

    public function foto(int $id)
    {
        $kategori = Kategori::query()->find($id);
        if (! $kategori || ! $kategori->foto_kategori) {
            return $this->error('Foto kategori tidak tersedia', 404);
        }

        $disk = Storage::disk('public');
        if (! $disk->exists($kategori->foto_kategori)) {
            return $this->error('Foto kategori tidak tersedia', 404);
        }

        $contents = $disk->get($kategori->foto_kategori);
        $mime = (new \finfo(FILEINFO_MIME_TYPE))->buffer($contents);
        if (! is_string($mime) || ! str_starts_with($mime, 'image/')) {
            return $this->error('Foto kategori tidak valid', 404);
        }

        return response($contents, 200, [
            'Content-Type' => $mime,
            'Cache-Control' => 'public, max-age=3600',
            'X-Content-Type-Options' => 'nosniff',
        ]);
    }

    public function destroy(int $id): JsonResponse
    {
        $kategori = $this->kategoriRepo->find($id);

        if (! $kategori) {
            return $this->error('Kategori tidak ditemukan', 404);
        }

        if ($kategori->barang()->count() > 0) {
            return $this->error('Kategori masih memiliki barang terkait', 422);
        }

        $fotoPath = $kategori->foto_kategori;
        $this->kategoriRepo->delete($kategori);
        if ($fotoPath) {
            Storage::disk('public')->delete($fotoPath);
        }

        return $this->success(null, 'Kategori berhasil dihapus');
    }
}
