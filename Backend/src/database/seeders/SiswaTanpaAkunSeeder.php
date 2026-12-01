<?php

namespace Database\Seeders;

use App\Models\Kelas;
use App\Models\Siswa;
use Illuminate\Database\Seeder;

class SiswaTanpaAkunSeeder extends Seeder
{
    /**
     * Siswa master tanpa akun, dipakai untuk menguji registrasi mobile
     * (NIS 2026999001 dan 2026999002).
     */
    public function run(): void
    {
        $students = [
            ['nis' => '2026999001', 'nama' => 'Rizky Maulana', 'kelas' => '10-A'],
            ['nis' => '2026999002', 'nama' => 'Sari Wulandari', 'kelas' => '10-A'],
        ];

        foreach ($students as $student) {
            $class = Kelas::where('nama_kelas', $student['kelas'])->firstOrFail();

            Siswa::updateOrCreate(
                ['nis' => $student['nis']],
                [
                    'user_id' => null,
                    'kelas_id' => $class->id,
                    'nama' => $student['nama'],
                    'alamat' => 'Jl. Pendidikan No. 99, Bandung',
                    'nomor_telepon' => null,
                    'status' => 'aktif',
                ],
            );
        }
    }
}
