<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('pengumpulan_tugas', function (Blueprint $table) {
            $table->id();
            $table->foreignId('tugas_id')->constrained('tugas')->cascadeOnDelete();
            $table->foreignId('siswa_id')->constrained('siswa');
            $table->string('file_jawaban', 500);
            $table->string('file_name')->nullable();
            $table->dateTime('waktu_kumpul');
            $table->enum('status', ['dikumpulkan', 'terlambat', 'dinilai'])->default('dikumpulkan');
            $table->decimal('nilai', 5, 2)->nullable();
            $table->text('catatan_guru')->nullable();
            $table->foreignId('dinilai_oleh')->nullable()->constrained('users')->nullOnDelete();
            $table->dateTime('dinilai_at')->nullable();
            $table->unique(['tugas_id', 'siswa_id']);   // 1 siswa 1 pengumpulan, upload ulang = update
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('pengumpulan_tugas');
    }
};
