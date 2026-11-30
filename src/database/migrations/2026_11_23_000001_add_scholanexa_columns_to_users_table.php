<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Menambah kolom ScholaNexa ke tabel users bawaan Laravel (name, email, password,
// email_verified_at sudah ada). OTP disimpan di tabel email_otps, bukan di users.
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->enum('role', ['admin', 'akademik', 'guru', 'siswa', 'orang_tua'])->default('siswa')->after('password');
            $table->boolean('is_active')->default(false)->after('role');
            $table->dateTime('last_login_at')->nullable()->after('is_active');
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn(['role', 'is_active', 'last_login_at']);
        });
    }
};
