<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class PengumpulanTugas extends Model
{
    protected $table = 'pengumpulan_tugas';

    protected $guarded = [];

    protected $casts = [
        'waktu_kumpul' => 'datetime',
        'nilai' => 'decimal:2',
        'dinilai_at' => 'datetime',
    ];

    public function tugas()
    {
        return $this->belongsTo(Tugas::class, 'tugas_id');
    }

    public function siswa()
    {
        return $this->belongsTo(Siswa::class, 'siswa_id');
    }

    public function dinilaiOleh()
    {
        return $this->belongsTo(User::class, 'dinilai_oleh');
    }
}
