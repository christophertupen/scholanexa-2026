<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Tagihan extends Model
{
    protected $table = 'tagihan';

    protected $guarded = [];

    protected $casts = [
        'jatuh_tempo' => 'date',
        'paid_at' => 'datetime',
        'override_at' => 'datetime',
        'nominal' => 'integer',
    ];

    public function siswa()
    {
        return $this->belongsTo(Siswa::class, 'siswa_id');
    }

    public function dioverrideOleh()
    {
        return $this->belongsTo(User::class, 'dioverride_oleh');
    }

    public function transaksiPembayaran()
    {
        return $this->hasMany(TransaksiPembayaran::class, 'tagihan_id');
    }
}
