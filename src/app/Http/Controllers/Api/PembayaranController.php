<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\OrangTua;
use App\Models\Tagihan;
use App\Services\PembayaranService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PembayaranController extends Controller
{
    public function __construct(private readonly PembayaranService $service) {}

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'tagihan_id' => ['required', 'exists:tagihan,id'],
            'orang_tua_id' => ['required', 'exists:orang_tua,id'],
            'order_id' => ['nullable', 'string', 'max:100', 'unique:transaksi_pembayaran,order_id'],
            'midtrans_transaction_id' => ['nullable', 'string', 'max:100'],
            'snap_token' => ['nullable', 'string'],
            'gross_amount' => ['nullable', 'integer', 'min:0'],
            'payment_type' => ['nullable', 'string', 'max:50'],
            'transaction_status' => ['nullable', 'string', 'max:30'],
            'fraud_status' => ['nullable', 'string', 'max:30'],
            'midtrans_response' => ['nullable', 'array'],
            'expired_at' => ['nullable', 'date'],
            'paid_at' => ['nullable', 'date'],
        ]);

        $transaksi = $this->service->catat(
            Tagihan::findOrFail($data['tagihan_id']),
            OrangTua::findOrFail($data['orang_tua_id']),
            $data,
        );

        return response()->json($transaksi->load(['tagihan.siswa', 'orang_tua']), 201);
    }
}
