<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class NilaiSemesterRiwayat extends Model
{
    protected $table = 'nilai_semester_riwayat';

    protected $guarded = [];

    const UPDATED_AT = null;

    protected $casts = [
        'perubahan' => 'array',
    ];

    public function nilai_semester()
    {
        return $this->belongsTo(NilaiSemester::class, 'nilai_semester_id');
    }

    public function diubahOleh()
    {
        return $this->belongsTo(User::class, 'diubah_oleh');
    }
}
