<?php

namespace Database\Seeders;

use App\Models\Kelas;
use App\Models\TahunAjaran;
use Illuminate\Database\Seeder;

class KelasSeeder extends Seeder
{
    public function run(): void
    {
        $tahunAjaran = TahunAjaran::where('is_active', true)->firstOrFail();

        $classes = [
            ['tingkat' => 10, 'nama_kelas' => '10-A'],
            ['tingkat' => 11, 'nama_kelas' => '11-A'],
            ['tingkat' => 12, 'nama_kelas' => '12-A'],
        ];

        foreach ($classes as $class) {
            Kelas::updateOrCreate(
                [
                    'tahun_ajaran_id' => $tahunAjaran->id,
                    'nama_kelas' => $class['nama_kelas'],
                ],
                [
                    'tingkat' => $class['tingkat'],
                ],
            );
        }
    }
}
