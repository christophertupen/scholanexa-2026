<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Siswa extends Model
{
    protected $table = 'siswa';

    protected $guarded = [];

    protected $casts = [
        'user_id' => 'integer',
        'kelas_id' => 'integer',
    ];

    public function user()
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function kelas()
    {
        return $this->belongsTo(Kelas::class, 'kelas_id');
    }

    public function siswaOrangTua()
    {
        return $this->hasMany(SiswaOrangTua::class, 'siswa_id');
    }

    public function orangTua()
    {
        return $this->belongsToMany(OrangTua::class, 'siswa_orang_tua')
            ->withPivot(['status', 'verified_at', 'verified_by', 'linked_via'])
            ->withTimestamps();
    }

    public function pengumpulanTugas()
    {
        return $this->hasMany(PengumpulanTugas::class, 'siswa_id');
    }

    public function nilaiSemester()
    {
        return $this->hasMany(NilaiSemester::class, 'siswa_id');
    }

    public function absensi()
    {
        return $this->hasMany(Absensi::class, 'siswa_id');
    }

    public function tagihan()
    {
        return $this->hasMany(Tagihan::class, 'siswa_id');
    }
}
