<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class NilaiSemester extends Model
{
    protected $table = 'nilai_semester';

    protected $guarded = [];

    protected $casts = [
        'nilai' => 'decimal:2',
    ];

    public function siswa()
    {
        return $this->belongsTo(Siswa::class, 'siswa_id');
    }

    public function mata_pelajaran()
    {
        return $this->belongsTo(MataPelajaran::class, 'mata_pelajaran_id');
    }

    public function guru()
    {
        return $this->belongsTo(Guru::class, 'guru_id');
    }

    public function kelas()
    {
        return $this->belongsTo(Kelas::class, 'kelas_id');
    }

    public function tahun_ajaran()
    {
        return $this->belongsTo(TahunAjaran::class, 'tahun_ajaran_id');
    }

    public function riwayat()
    {
        return $this->hasMany(NilaiSemesterRiwayat::class, 'nilai_semester_id');
    }
}
