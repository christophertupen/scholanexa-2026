<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('nilai_semester_riwayat', function (Blueprint $table) {
            $table->id();
            $table->foreignId('nilai_semester_id')->constrained('nilai_semester')->cascadeOnDelete();
            $table->foreignId('diubah_oleh')->constrained('users');
            $table->enum('aksi', ['dibuat', 'diubah']);
            $table->json('perubahan')->nullable();   // {nilai: {lama, baru}, ...}
            $table->timestamp('created_at')->useCurrent();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('nilai_semester_riwayat');
    }
};
