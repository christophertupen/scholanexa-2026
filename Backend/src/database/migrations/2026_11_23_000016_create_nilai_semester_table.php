<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('nilai_semester', function (Blueprint $table) {
            $table->id();
            $table->foreignId('siswa_id')->constrained('siswa');
            $table->foreignId('mata_pelajaran_id')->constrained('mata_pelajaran');
            $table->foreignId('guru_id')->constrained('guru');
            $table->foreignId('kelas_id')->constrained('kelas');
            $table->foreignId('tahun_ajaran_id')->constrained('tahun_ajaran');
            $table->enum('semester', ['ganjil', 'genap']);
            $table->decimal('nilai', 5, 2);   // 0-100, divalidasi di aplikasi
            $table->text('catatan_guru')->nullable();
            $table->enum('status_lulus', ['lulus', 'tidak_lulus'])->nullable();
            $table->unique(['siswa_id', 'mata_pelajaran_id', 'semester', 'tahun_ajaran_id'], 'nilai_semester_unik');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('nilai_semester');
    }
};
