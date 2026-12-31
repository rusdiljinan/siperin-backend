<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class KategoriResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'nama_kategori' => $this->nama_kategori,
            'deskripsi' => $this->deskripsi,
            'foto' => $this->foto_kategori ? url("/api/kategori/{$this->id}/foto") : null,
            'foto_url' => $this->foto_kategori ? url("/api/kategori/{$this->id}/foto") : null,
            'has_foto' => filled($this->foto_kategori),
            'jumlah_barang' => $this->whenCounted('barang'),
        ];
    }
}
