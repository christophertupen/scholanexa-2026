<?php

namespace App\Services;

use App\Models\Absensi;
use App\Models\Jadwal;
use Illuminate\Support\Collection;

class AbsensiService
{
    /**
     * Catat atau perbarui satu baris absensi.
     */
    public function catat(array $data): Absensi
    {
        return Absensi::updateOrCreate(
            [
                'jadwal_id' => $data['jadwal_id'],
                'siswa_id' => $data['siswa_id'],
                'tanggal' => $data['tanggal'],
            ],
            [
                'guru_id' => $data['guru_id'],
                'status_kehadiran' => $data['status_kehadiran'],
                'keterangan' => $data['keterangan'] ?? null,
            ],
        );
    }

    /**
     * Catat absensi untuk banyak siswa pada satu jadwal/tanggal.
     *
     * @param  array<int, array{siswa_id:int, status_kehadiran:string, keterangan?:?string}>  $items
     * @return Collection<int, Absensi>
     */
    public function catatBanyak(Jadwal $jadwal, string $tanggal, array $items): Collection
    {
        return collect($items)->map(fn (array $item): Absensi => $this->catat([
            'jadwal_id' => $jadwal->id,
            'guru_id' => $jadwal->guru_id,
            'siswa_id' => $item['siswa_id'],
            'tanggal' => $tanggal,
            'status_kehadiran' => $item['status_kehadiran'],
            'keterangan' => $item['keterangan'] ?? null,
        ]));
    }
}
