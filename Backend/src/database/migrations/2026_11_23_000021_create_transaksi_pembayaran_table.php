<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('transaksi_pembayaran', function (Blueprint $table) {
            $table->id();
            $table->foreignId('tagihan_id')->constrained('tagihan');
            $table->foreignId('orang_tua_id')->constrained('orang_tua');
            $table->string('order_id', 100)->unique();
            $table->string('midtrans_transaction_id', 100)->nullable()->unique();
            $table->string('snap_token')->nullable();
            $table->integer('gross_amount');
            $table->string('payment_type', 50)->nullable();
            $table->string('transaction_status', 30)->nullable();
            $table->string('fraud_status', 30)->nullable();
            $table->json('midtrans_response')->nullable();
            $table->dateTime('expired_at')->nullable();
            $table->dateTime('paid_at')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('transaksi_pembayaran');
    }
};
