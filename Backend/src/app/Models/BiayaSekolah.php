<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class BiayaSekolah extends Model
{
    protected $table = 'biaya_sekolah';

    protected $guarded = [];

    protected $casts = [
        'tingkat' => 'integer',
        'nominal' => 'integer',
    ];

    public function tahun_ajaran()
    {
        return $this->belongsTo(TahunAjaran::class, 'tahun_ajaran_id');
    }
}
