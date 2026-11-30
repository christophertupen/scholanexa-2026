<?php

namespace Database\Seeders;

use App\Models\Guru;
use App\Models\Kelas;
use App\Models\MataPelajaran;
use App\Models\Tugas;
use Illuminate\Database\Seeder;

class TugasSeeder extends Seeder
{
    public function run(): void
    {
        $tasks = [
            ['kelas' => '10-A', 'mapel' => 'MAT-01', 'guru' => '198001012005011001', 'judul' => 'Latihan Aljabar', 'deskripsi' => 'Kerjakan 20 soal operasi aljabar.'],
            ['kelas' => '10-A', 'mapel' => 'BIN-01', 'guru' => '198502022010012002', 'judul' => 'Menulis Teks Deskripsi', 'deskripsi' => 'Tulis teks deskripsi tentang lingkungan sekolah.'],
            ['kelas' => '11-A', 'mapel' => 'MAT-01', 'guru' => '198001012005011001', 'judul' => 'Grafik Fungsi Kuadrat', 'deskripsi' => 'Gambar grafik dan tentukan titik puncak.'],
            ['kelas' => '12-A', 'mapel' => 'MAT-01', 'guru' => '198001012005011001', 'judul' => 'Soal Limit', 'deskripsi' => 'Selesaikan 15 soal limit fungsi.'],
        ];

        foreach ($tasks as $item) {
            $class = Kelas::where('nama_kelas', $item['kelas'])->firstOrFail();
            $subject = MataPelajaran::where('kode_mapel', $item['mapel'])->firstOrFail();
            $teacher = Guru::where('nip', $item['guru'])->firstOrFail();

            Tugas::updateOrCreate(
                [
                    'guru_id' => $teacher->id,
                    'mata_pelajaran_id' => $subject->id,
                    'kelas_id' => $class->id,
                    'judul' => $item['judul'],
                ],
                [
                    'deskripsi' => $item['deskripsi'],
                    'deadline' => now()->addDays(7),
                ],
            );
        }
    }
}
