<?php

namespace Database\Seeders;

use App\Models\Absensi;
use App\Models\Jadwal;
use App\Models\Siswa;
use Illuminate\Database\Seeder;

class AbsensiSeeder extends Seeder
{
    public function run(): void
    {
        $jadwal = Jadwal::where('hari', 'senin')
            ->whereHas('kelas', fn ($query) => $query->where('nama_kelas', '10-A'))
            ->whereHas('mata_pelajaran', fn ($query) => $query->where('kode_mapel', 'MAT-01'))
            ->firstOrFail();

        $tanggal = now()->startOfWeek()->subWeek()->toDateString();
        $students = Siswa::where('kelas_id', $jadwal->kelas_id)->orderBy('nis')->get();

        foreach ($students as $index => $student) {
            Absensi::updateOrCreate(
                [
                    'jadwal_id' => $jadwal->id,
                    'siswa_id' => $student->id,
                    'tanggal' => $tanggal,
                ],
                [
                    'guru_id' => $jadwal->guru_id,
                    'status_kehadiran' => $index === 0 ? 'hadir' : ($index === 1 ? 'izin' : 'hadir'),
                    'keterangan' => $index === 1 ? 'Acara keluarga.' : null,
                ],
            );
        }
    }
}
