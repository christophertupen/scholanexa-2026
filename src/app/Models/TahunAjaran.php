<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class TahunAjaran extends Model
{
    protected $table = 'tahun_ajaran';

    protected $guarded = [];

    protected $casts = [
        'tanggal_mulai' => 'date',
        'tanggal_selesai' => 'date',
        'is_active' => 'boolean',
    ];

    public function kelas()
    {
        return $this->hasMany(Kelas::class, 'tahun_ajaran_id');
    }

    public function biayaSekolah()
    {
        return $this->hasMany(BiayaSekolah::class, 'tahun_ajaran_id');
    }

    public function nilaiSemester()
    {
        return $this->hasMany(NilaiSemester::class, 'tahun_ajaran_id');
    }
}
