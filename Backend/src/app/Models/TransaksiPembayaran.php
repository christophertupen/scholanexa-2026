<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class TransaksiPembayaran extends Model
{
    protected $table = 'transaksi_pembayaran';

    protected $guarded = [];

    protected $casts = [
        'midtrans_response' => 'array',
        'expired_at' => 'datetime',
        'paid_at' => 'datetime',
        'gross_amount' => 'integer',
    ];

    public function tagihan()
    {
        return $this->belongsTo(Tagihan::class, 'tagihan_id');
    }

    public function orang_tua()
    {
        return $this->belongsTo(OrangTua::class, 'orang_tua_id');
    }
}
