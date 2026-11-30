<?php

namespace Database\Seeders;

use App\Models\BiayaSekolah;
use App\Models\Siswa;
use App\Models\Tagihan;
use App\Models\TahunAjaran;
use Illuminate\Database\Seeder;

class TagihanSeeder extends Seeder
{
    public function run(): void
    {
        $tahunAjaran = TahunAjaran::where('is_active', true)->firstOrFail();
        $periode = now()->format('Y-m');

        foreach (Siswa::with('kelas')->get() as $siswa) {
            foreach (['spp', 'buku'] as $jenis) {
                $biaya = BiayaSekolah::where([
                    'tahun_ajaran_id' => $tahunAjaran->id,
                    'tingkat' => $siswa->kelas->tingkat,
                    'jenis' => $jenis,
                ])->first();

                if (! $biaya) {
                    continue;
                }

                Tagihan::updateOrCreate(
                    [
                        'siswa_id' => $siswa->id,
                        'jenis' => $jenis,
                        'periode' => $jenis === 'spp' ? $periode : null,
                    ],
                    [
                        'nominal' => $biaya->nominal,
                        'jatuh_tempo' => now()->addDays(10)->toDateString(),
                        'status' => 'belum',
                    ],
                );
            }
        }
    }
}
