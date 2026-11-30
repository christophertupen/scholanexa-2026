<?php

namespace Database\Seeders;

use App\Models\Guru;
use App\Models\Jadwal;
use App\Models\Kelas;
use App\Models\MataPelajaran;
use Illuminate\Database\Seeder;

class JadwalSeeder extends Seeder
{
    public function run(): void
    {
        $jadwal = [
            // 10-A
            ['kelas' => '10-A', 'hari' => 'senin', 'mulai' => '07:00', 'selesai' => '08:30', 'mapel' => 'MAT-01', 'guru' => '198001012005011001', 'ruang' => 'R-101'],
            ['kelas' => '10-A', 'hari' => 'senin', 'mulai' => '08:30', 'selesai' => '10:00', 'mapel' => 'BIN-01', 'guru' => '198502022010012002', 'ruang' => 'R-101'],
            ['kelas' => '10-A', 'hari' => 'selasa', 'mulai' => '07:00', 'selesai' => '08:30', 'mapel' => 'IPA-01', 'guru' => '199003032015011003', 'ruang' => 'LAB-1'],
            ['kelas' => '10-A', 'hari' => 'rabu', 'mulai' => '07:00', 'selesai' => '08:30', 'mapel' => 'INF-01', 'guru' => '198001012005011001', 'ruang' => 'LAB-2'],
            ['kelas' => '10-A', 'hari' => 'kamis', 'mulai' => '07:00', 'selesai' => '08:30', 'mapel' => 'BIG-01', 'guru' => '198502022010012002', 'ruang' => 'R-101'],
            ['kelas' => '10-A', 'hari' => 'jumat', 'mulai' => '07:00', 'selesai' => '08:30', 'mapel' => 'IPS-01', 'guru' => '199003032015011003', 'ruang' => 'R-101'],

            // 11-A
            ['kelas' => '11-A', 'hari' => 'senin', 'mulai' => '10:00', 'selesai' => '11:30', 'mapel' => 'MAT-01', 'guru' => '198001012005011001', 'ruang' => 'R-201'],
            ['kelas' => '11-A', 'hari' => 'senin', 'mulai' => '13:00', 'selesai' => '14:30', 'mapel' => 'BIN-01', 'guru' => '198502022010012002', 'ruang' => 'R-201'],
            ['kelas' => '11-A', 'hari' => 'selasa', 'mulai' => '10:00', 'selesai' => '11:30', 'mapel' => 'IPA-01', 'guru' => '199003032015011003', 'ruang' => 'LAB-1'],
            ['kelas' => '11-A', 'hari' => 'rabu', 'mulai' => '10:00', 'selesai' => '11:30', 'mapel' => 'INF-01', 'guru' => '198001012005011001', 'ruang' => 'LAB-2'],
            ['kelas' => '11-A', 'hari' => 'kamis', 'mulai' => '10:00', 'selesai' => '11:30', 'mapel' => 'BIG-01', 'guru' => '198502022010012002', 'ruang' => 'R-201'],
            ['kelas' => '11-A', 'hari' => 'jumat', 'mulai' => '10:00', 'selesai' => '11:30', 'mapel' => 'IPS-01', 'guru' => '199003032015011003', 'ruang' => 'R-201'],

            // 12-A
            ['kelas' => '12-A', 'hari' => 'senin', 'mulai' => '13:00', 'selesai' => '14:30', 'mapel' => 'MAT-01', 'guru' => '198001012005011001', 'ruang' => 'R-301'],
            ['kelas' => '12-A', 'hari' => 'selasa', 'mulai' => '13:00', 'selesai' => '14:30', 'mapel' => 'BIN-01', 'guru' => '198502022010012002', 'ruang' => 'R-301'],
            ['kelas' => '12-A', 'hari' => 'rabu', 'mulai' => '13:00', 'selesai' => '14:30', 'mapel' => 'IPA-01', 'guru' => '199003032015011003', 'ruang' => 'LAB-1'],
            ['kelas' => '12-A', 'hari' => 'kamis', 'mulai' => '13:00', 'selesai' => '14:30', 'mapel' => 'INF-01', 'guru' => '198001012005011001', 'ruang' => 'LAB-2'],
            ['kelas' => '12-A', 'hari' => 'jumat', 'mulai' => '13:00', 'selesai' => '14:30', 'mapel' => 'BIG-01', 'guru' => '198502022010012002', 'ruang' => 'R-301'],
            ['kelas' => '12-A', 'hari' => 'sabtu', 'mulai' => '07:00', 'selesai' => '08:30', 'mapel' => 'IPS-01', 'guru' => '199003032015011003', 'ruang' => 'R-301'],
        ];

        foreach ($jadwal as $item) {
            $class = Kelas::where('nama_kelas', $item['kelas'])->firstOrFail();
            $subject = MataPelajaran::where('kode_mapel', $item['mapel'])->firstOrFail();
            $teacher = Guru::where('nip', $item['guru'])->firstOrFail();

            Jadwal::updateOrCreate(
                [
                    'kelas_id' => $class->id,
                    'hari' => $item['hari'],
                    'jam_mulai' => $item['mulai'],
                ],
                [
                    'guru_id' => $teacher->id,
                    'mata_pelajaran_id' => $subject->id,
                    'jam_selesai' => $item['selesai'],
                    'ruang' => $item['ruang'],
                ],
            );
        }
    }
}
