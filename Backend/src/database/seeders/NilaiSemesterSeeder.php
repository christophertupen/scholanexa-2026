<?php

namespace Database\Seeders;

use App\Models\Guru;
use App\Models\MataPelajaran;
use App\Models\NilaiSemester;
use App\Models\Siswa;
use App\Models\TahunAjaran;
use Illuminate\Database\Seeder;

class NilaiSemesterSeeder extends Seeder
{
    public function run(): void
    {
        $tahunAjaran = TahunAjaran::where('is_active', true)->firstOrFail();
        $subjects = MataPelajaran::whereIn('kode_mapel', ['MAT-01', 'BIN-01'])->get();

        foreach (Siswa::with('kelas')->get() as $student) {
            foreach ($subjects as $subject) {
                $teacher = Guru::whereHas('mataPelajaran', fn ($query) => $query->where('mata_pelajaran_id', $subject->id))
                    ->first();

                if (! $teacher) {
                    continue;
                }

                $nilai = 70 + ((int) substr($student->nis, -1) * 3) + ($subject->kode_mapel === 'MAT-01' ? 2 : 0);

                NilaiSemester::updateOrCreate(
                    [
                        'siswa_id' => $student->id,
                        'mata_pelajaran_id' => $subject->id,
                        'semester' => 'ganjil',
                        'tahun_ajaran_id' => $tahunAjaran->id,
                    ],
                    [
                        'guru_id' => $teacher->id,
                        'kelas_id' => $student->kelas_id,
                        'nilai' => min($nilai, 100),
                        'catatan_guru' => 'Nilai contoh dari seeder.',
                        'status_lulus' => $nilai >= 75 ? 'lulus' : 'tidak_lulus',
                    ],
                );
            }
        }
    }
}
