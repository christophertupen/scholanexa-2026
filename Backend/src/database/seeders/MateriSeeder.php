<?php

namespace Database\Seeders;

use App\Models\Guru;
use App\Models\Kelas;
use App\Models\MataPelajaran;
use App\Models\Materi;
use Illuminate\Database\Seeder;

class MateriSeeder extends Seeder
{
    public function run(): void
    {
        $materials = [
            ['kelas' => '10-A', 'mapel' => 'MAT-01', 'guru' => '198001012005011001', 'judul' => 'Pengantar Aljabar', 'deskripsi' => 'Bentuk aljabar, variabel, dan operasi dasar.'],
            ['kelas' => '10-A', 'mapel' => 'BIN-01', 'guru' => '198502022010012002', 'judul' => 'Teks Deskripsi', 'deskripsi' => 'Struktur dan kaidah kebahasaan teks deskripsi.'],
            ['kelas' => '11-A', 'mapel' => 'MAT-01', 'guru' => '198001012005011001', 'judul' => 'Fungsi Kuadrat', 'deskripsi' => 'Grafik, akar, dan penerapan fungsi kuadrat.'],
            ['kelas' => '11-A', 'mapel' => 'PAI-01', 'guru' => '199003032015011003', 'judul' => 'Akidah dan Akhlak', 'deskripsi' => 'Akidah, ibadah, dan akhlak dalam kehidupan sehari-hari.'],
            ['kelas' => '12-A', 'mapel' => 'MAT-01', 'guru' => '198001012005011001', 'judul' => 'Limit Fungsi', 'deskripsi' => 'Konsep limit dan teknik penyelesaiannya.'],
            ['kelas' => '12-A', 'mapel' => 'BIG-01', 'guru' => '198502022010012002', 'judul' => 'Descriptive Text', 'deskripsi' => 'Structure and language features of descriptive text.'],
        ];

        foreach ($materials as $item) {
            $class = Kelas::where('nama_kelas', $item['kelas'])->firstOrFail();
            $subject = MataPelajaran::where('kode_mapel', $item['mapel'])->firstOrFail();
            $teacher = Guru::where('nip', $item['guru'])->firstOrFail();

            Materi::updateOrCreate(
                [
                    'guru_id' => $teacher->id,
                    'mata_pelajaran_id' => $subject->id,
                    'kelas_id' => $class->id,
                    'judul' => $item['judul'],
                ],
                [
                    'deskripsi' => $item['deskripsi'],
                ],
            );
        }
    }
}
