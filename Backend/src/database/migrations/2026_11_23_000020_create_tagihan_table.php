<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('tagihan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('siswa_id')->constrained('siswa');
            $table->enum('jenis', ['spp', 'buku', 'seragam']);
            $table->string('periode', 7)->nullable();   // 'YYYY-MM' untuk SPP
            $table->integer('nominal');   // rupiah
            $table->date('jatuh_tempo');
            $table->enum('status', ['belum', 'lunas'])->default('belum');
            $table->dateTime('paid_at')->nullable();
            $table->foreignId('dioverride_oleh')->nullable()->constrained('users')->nullOnDelete();
            $table->dateTime('override_at')->nullable();
            $table->text('override_alasan')->nullable();
            $table->index(['siswa_id', 'status']);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('tagihan');
    }
};
