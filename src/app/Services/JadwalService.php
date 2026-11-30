<?php

namespace App\Services;

use App\Models\Jadwal;
use Illuminate\Support\Carbon;

class JadwalService
{
    /**
     * Periksa apakah jadwal baru/diubah valid dan tidak bentrok dengan jadwal lain.
     * Mengembalikan pesan error jika tidak valid/bentrok, atau null jika aman.
     */
    public function cekBentrok(array $data, ?int $ignoreId = null): ?string
    {
        if (
            empty($data['kelas_id']) ||
            empty($data['guru_id']) ||
            empty($data['hari']) ||
            empty($data['jam_mulai']) ||
            empty($data['jam_selesai'])
        ) {
            return null;
        }

        $mulaiBaru = Carbon::parse((string) $data['jam_mulai'])->format('H:i:s');
        $selesaiBaru = Carbon::parse((string) $data['jam_selesai'])->format('H:i:s');

        if ($selesaiBaru <= $mulaiBaru) {
            return 'Jam selesai harus lebih besar dari jam mulai.';
        }

        $kelasId = (int) $data['kelas_id'];
        $guruId = (int) $data['guru_id'];

        $candidates = Jadwal::query()
            ->where('hari', $data['hari'])
            ->where(function ($query) use ($kelasId, $guruId): void {
                $query->where('kelas_id', $kelasId)
                    ->orWhere('guru_id', $guruId);
            })
            ->when($ignoreId !== null, fn ($query) => $query->where('id', '!=', $ignoreId))
            ->get(['id', 'kelas_id', 'guru_id', 'jam_mulai', 'jam_selesai']);

        $guruBentrok = false;

        foreach ($candidates as $existing) {
            $mulaiLama = Carbon::parse((string) $existing->jam_mulai)->format('H:i:s');
            $selesaiLama = Carbon::parse((string) $existing->jam_selesai)->format('H:i:s');

            if ($mulaiBaru < $selesaiLama && $selesaiBaru > $mulaiLama) {
                if ((int) $existing->kelas_id === $kelasId) {
                    return 'Jadwal kelas bentrok dengan jadwal lain pada hari dan jam tersebut.';
                }

                if ((int) $existing->guru_id === $guruId) {
                    $guruBentrok = true;
                }
            }
        }

        if ($guruBentrok) {
            return 'Jadwal guru bentrok dengan jadwal lain pada hari dan jam tersebut.';
        }

        return null;
    }
}
