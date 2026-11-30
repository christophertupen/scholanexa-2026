<?php

namespace Database\Seeders;

use App\Models\BiayaSekolah;
use App\Models\TahunAjaran;
use Illuminate\Database\Seeder;

class BiayaSekolahSeeder extends Seeder
{
    public function run(): void
    {
        $tahunAjaran = TahunAjaran::where('is_active', true)->firstOrFail();

        $biaya = [
            ['tingkat' => 10, 'jenis' => 'spp', 'nominal' => 500000],
            ['tingkat' => 10, 'jenis' => 'buku', 'nominal' => 750000],
            ['tingkat' => 10, 'jenis' => 'seragam', 'nominal' => 900000],
            ['tingkat' => 11, 'jenis' => 'spp', 'nominal' => 550000],
            ['tingkat' => 11, 'jenis' => 'buku', 'nominal' => 800000],
            ['tingkat' => 11, 'jenis' => 'seragam', 'nominal' => 900000],
            ['tingkat' => 12, 'jenis' => 'spp', 'nominal' => 600000],
            ['tingkat' => 12, 'jenis' => 'buku', 'nominal' => 850000],
            ['tingkat' => 12, 'jenis' => 'seragam', 'nominal' => 950000],
        ];

        foreach ($biaya as $item) {
            BiayaSekolah::updateOrCreate(
                [
                    'tahun_ajaran_id' => $tahunAjaran->id,
                    'tingkat' => $item['tingkat'],
                    'jenis' => $item['jenis'],
                ],
                [
                    'nominal' => $item['nominal'],
                    'keterangan' => strtoupper($item['jenis']) . ' tingkat ' . $item['tingkat'],
                ],
            );
        }
    }
}
