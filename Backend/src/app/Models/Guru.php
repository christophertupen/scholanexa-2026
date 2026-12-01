<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Guru extends Model
{
    protected $table = 'guru';

    protected $guarded = [];

    public function user()
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function guruMataPelajaran()
    {
        return $this->hasMany(GuruMataPelajaran::class, 'guru_id');
    }

    public function mataPelajaran()
    {
        return $this->belongsToMany(MataPelajaran::class, 'guru_mata_pelajaran')
            ->withTimestamps();
    }

    public function jadwal()
    {
        return $this->hasMany(Jadwal::class, 'guru_id');
    }

    public function materi()
    {
        return $this->hasMany(Materi::class, 'guru_id');
    }

    public function tugas()
    {
        return $this->hasMany(Tugas::class, 'guru_id');
    }

    public function nilaiSemester()
    {
        return $this->hasMany(NilaiSemester::class, 'guru_id');
    }

    public function absensi()
    {
        return $this->hasMany(Absensi::class, 'guru_id');
    }

    public function bankSoal()
    {
        return $this->hasMany(BankSoal::class, 'guru_id');
    }
}
