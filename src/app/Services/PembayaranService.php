<?php

namespace App\Services;

use App\Models\OrangTua;
use App\Models\Tagihan;
use App\Models\TransaksiPembayaran;
use Illuminate\Support\Facades\DB;

class PembayaranService
{
    /**
     * Catat transaksi pembayaran dan tandai tagihan lunas jika sudah settlement.
     */
    public function catat(Tagihan $tagihan, OrangTua $orangTua, array $data = []): TransaksiPembayaran
    {
        return DB::transaction(function () use ($tagihan, $orangTua, $data): TransaksiPembayaran {
            $status = $data['transaction_status'] ?? 'pending';

            $transaksi = TransaksiPembayaran::create([
                'tagihan_id' => $tagihan->id,
                'orang_tua_id' => $orangTua->id,
                'order_id' => $data['order_id'] ?? 'INV-' . $tagihan->id . '-' . now()->timestamp,
                'midtrans_transaction_id' => $data['midtrans_transaction_id'] ?? null,
                'snap_token' => $data['snap_token'] ?? null,
                'gross_amount' => $data['gross_amount'] ?? $tagihan->nominal,
                'payment_type' => $data['payment_type'] ?? null,
                'transaction_status' => $status,
                'fraud_status' => $data['fraud_status'] ?? null,
                'midtrans_response' => $data['midtrans_response'] ?? null,
                'expired_at' => $data['expired_at'] ?? now()->addDay(),
                'paid_at' => $data['paid_at'] ?? null,
            ]);

            if (in_array($status, ['settlement', 'capture'], true)) {
                $tagihan->update([
                    'status' => 'lunas',
                    'paid_at' => $data['paid_at'] ?? now(),
                ]);
            }

            return $transaksi->refresh();
        });
    }
}
