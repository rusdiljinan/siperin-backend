<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('kategori', function (Blueprint $table) {
            if (! Schema::hasColumn('kategori', 'foto_kategori')) {
                $table->string('foto_kategori')->nullable()->after('deskripsi');
            }
        });

        Schema::table('barang', function (Blueprint $table) {
            if (! Schema::hasColumn('barang', 'foto_barang_2')) {
                $table->string('foto_barang_2')->nullable()->after('foto_barang');
            }
        });
    }

    public function down(): void
    {
        Schema::table('kategori', function (Blueprint $table) {
            if (Schema::hasColumn('kategori', 'foto_kategori')) {
                $table->dropColumn('foto_kategori');
            }
        });

        Schema::table('barang', function (Blueprint $table) {
            if (Schema::hasColumn('barang', 'foto_barang_2')) {
                $table->dropColumn('foto_barang_2');
            }
        });
    }
};
