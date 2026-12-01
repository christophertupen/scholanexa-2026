<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('email_otps', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained('users')->cascadeOnDelete();
            $table->enum('purpose', ['registrasi', 'ganti_email']);
            $table->string('email_target');
            $table->string('code_hash');
            $table->dateTime('expires_at');
            $table->integer('attempts')->default(0);
            $table->dateTime('last_sent_at')->nullable();
            $table->dateTime('consumed_at')->nullable();
            $table->index(['user_id', 'purpose']);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('email_otps');
    }
};
