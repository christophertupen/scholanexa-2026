<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class SiswaOrangTua extends Model
{
    protected $table = 'siswa_orang_tua';

    protected $guarded = [];

    protected $casts = [
        'verified_at' => 'datetime',
    ];

    public function siswa()
    {
        return $this->belongsTo(Siswa::class, 'siswa_id');
    }

    public function orang_tua()
    {
        return $this->belongsTo(OrangTua::class, 'orang_tua_id');
    }

    public function verifiedBy()
    {
        return $this->belongsTo(User::class, 'verified_by');
    }
}
