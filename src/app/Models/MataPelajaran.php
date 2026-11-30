<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class MataPelajaran extends Model
{
    protected $table = 'mata_pelajaran';

    protected $guarded = [];

    public function guruMataPelajaran()
    {
        return $this->hasMany(GuruMataPelajaran::class, 'mata_pelajaran_id');
    }

    public function guru()
    {
        return $this->belongsToMany(Guru::class, 'guru_mata_pelajaran')
            ->withTimestamps();
    }

    public function jadwal()
    {
        return $this->hasMany(Jadwal::class, 'mata_pelajaran_id');
    }

    public function materi()
    {
        return $this->hasMany(Materi::class, 'mata_pelajaran_id');
    }

    public function tugas()
    {
        return $this->hasMany(Tugas::class, 'mata_pelajaran_id');
    }

    public function nilaiSemester()
    {
        return $this->hasMany(NilaiSemester::class, 'mata_pelajaran_id');
    }

    public function bankSoal()
    {
        return $this->hasMany(BankSoal::class, 'mata_pelajaran_id');
    }
}
