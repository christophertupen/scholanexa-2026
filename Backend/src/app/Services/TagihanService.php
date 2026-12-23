<?php

namespace App\Services;

use App\Models\BiayaSekolah;
use App\Models\Siswa;
use App\Models\Tagihan;
use App\Models\TahunAjaran;
use InvalidArgumentException;

class TagihanService
{
    /**
     * Buat tagihan berdasarkan biaya sekolah pada tahun ajaran aktif.
     */
    public function generate(
        Siswa $siswa,
        string $jenis,
        ?string $periode = null,
        ?TahunAjaran $tahunAjaran = null,
    ): Tagihan {
        $tahunAjaran ??= TahunAjaran::where('is_active', true)->firstOrFail();

        if ($periode !== null && ! preg_match('/^\d{4}-(0[1-9]|1[0-2])$/', $periode)) {
            throw new InvalidArgumentException('Periode tagihan harus berformat YYYY-MM.');
        }

        $biaya = BiayaSekolah::where([
            'tahun_ajaran_id' => $tahunAjaran->id,
            'tingkat' => $siswa->kelas->tingkat,
            'jenis' => $jenis,
        ])->firstOrFail();

        return Tagihan::firstOrCreate(
            [
                'siswa_id' => $siswa->id,
                'jenis' => $jenis,
                'periode' => $jenis === 'spp' ? ($periode ?? now()->format('Y-m')) : $periode,
            ],
            [
                'nominal' => $biaya->nominal,
                'jatuh_tempo' => now()->addDays(10)->toDateString(),
                'status' => 'belum',
            ],
        );
    }
}
