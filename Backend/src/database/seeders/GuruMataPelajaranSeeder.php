<?php

namespace Database\Seeders;

use App\Models\Guru;
use App\Models\GuruMataPelajaran;
use App\Models\MataPelajaran;
use Illuminate\Database\Seeder;

class GuruMataPelajaranSeeder extends Seeder
{
    public function run(): void
    {
        $mapping = [
            '198001012005011001' => ['MAT-01', 'INF-01'],
            '198502022010012002' => ['BIN-01', 'BIG-01'],
            '199003032015011003' => ['IPA-01', 'IPS-01'],
        ];

        foreach ($mapping as $nip => $codes) {
            $guru = Guru::where('nip', $nip)->firstOrFail();

            foreach ($codes as $code) {
                $subject = MataPelajaran::where('kode_mapel', $code)->firstOrFail();

                GuruMataPelajaran::updateOrCreate([
                    'guru_id' => $guru->id,
                    'mata_pelajaran_id' => $subject->id,
                ]);
            }
        }
    }
}
