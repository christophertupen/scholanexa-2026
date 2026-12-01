<?php

namespace Database\Seeders;

use App\Models\PengumpulanTugas;
use App\Models\Siswa;
use App\Models\Tugas;
use Illuminate\Database\Seeder;

class PengumpulanTugasSeeder extends Seeder
{
    public function run(): void
    {
        $tugas = Tugas::where('judul', 'Latihan Aljabar')->firstOrFail();
        $students = Siswa::whereHas('kelas', fn ($query) => $query->where('nama_kelas', '10-A'))
            ->orderBy('nis')
            ->take(2)
            ->get();

        foreach ($students as $index => $student) {
            PengumpulanTugas::updateOrCreate(
                [
                    'tugas_id' => $tugas->id,
                    'siswa_id' => $student->id,
                ],
                [
                    'file_jawaban' => 'tugas/jawaban-' . $student->nis . '.pdf',
                    'file_name' => 'jawaban-' . $student->nis . '.pdf',
                    'waktu_kumpul' => now()->subDays(1)->addMinutes($index * 10),
                    'status' => 'dikumpulkan',
                ],
            );
        }
    }
}
