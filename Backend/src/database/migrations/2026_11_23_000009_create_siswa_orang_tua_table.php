<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('siswa_orang_tua', function (Blueprint $table) {
            $table->id();
            $table->foreignId('siswa_id')->constrained('siswa');
            $table->foreignId('orang_tua_id')->constrained('orang_tua');
            $table->enum('status', ['pending', 'active'])->default('pending');
            $table->dateTime('verified_at')->nullable();
            $table->foreignId('verified_by')->nullable()->constrained('users')->nullOnDelete();
            $table->enum('linked_via', ['nis', 'manual', 'google'])->default('nis');
            $table->unique(['siswa_id', 'orang_tua_id']);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('siswa_orang_tua');
    }
};
