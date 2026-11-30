<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class OrangTua extends Model
{
    protected $table = 'orang_tua';

    protected $guarded = [];

    public function user()
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function siswaOrangTua()
    {
        return $this->hasMany(SiswaOrangTua::class, 'orang_tua_id');
    }

    public function siswa()
    {
        return $this->belongsToMany(Siswa::class, 'siswa_orang_tua')
            ->withPivot(['status', 'verified_at', 'verified_by', 'linked_via'])
            ->withTimestamps();
    }

    public function transaksiPembayaran()
    {
        return $this->hasMany(TransaksiPembayaran::class, 'orang_tua_id');
    }
}
