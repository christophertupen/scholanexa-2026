<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('biaya_sekolah', function (Blueprint $table) {
            $table->id();
            $table->foreignId('tahun_ajaran_id')->constrained('tahun_ajaran');
            $table->integer('tingkat');   // 10, 11, 12
            $table->enum('jenis', ['spp', 'buku', 'seragam']);
            $table->integer('nominal');
            $table->string('keterangan')->nullable();
            $table->unique(['tahun_ajaran_id', 'tingkat', 'jenis']);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('biaya_sekolah');
    }
};
