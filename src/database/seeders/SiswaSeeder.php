<?php

namespace Database\Seeders;

use App\Models\Kelas;
use App\Models\Siswa;
use App\Models\User;
use Illuminate\Database\Seeder;

class SiswaSeeder extends Seeder
{
    public function run(): void
    {
        $students = [
            ['email' => 'siswa1@scholanexa.test', 'nis' => '2026001', 'nama' => 'Andi Pratama', 'kelas' => '10-A', 'telepon' => '082100000001'],
            ['email' => 'siswa2@scholanexa.test', 'nis' => '2026002', 'nama' => 'Bunga Lestari', 'kelas' => '10-A', 'telepon' => '082100000002'],
            ['email' => 'siswa3@scholanexa.test', 'nis' => '2026003', 'nama' => 'Citra Dewi', 'kelas' => '11-A', 'telepon' => '082100000003'],
            ['email' => 'siswa4@scholanexa.test', 'nis' => '2026004', 'nama' => 'Dimas Saputra', 'kelas' => '11-A', 'telepon' => '082100000004'],
            ['email' => 'siswa5@scholanexa.test', 'nis' => '2026005', 'nama' => 'Eka Putri', 'kelas' => '12-A', 'telepon' => '082100000005'],
            ['email' => 'siswa6@scholanexa.test', 'nis' => '2026006', 'nama' => 'Fajar Nugroho', 'kelas' => '12-A', 'telepon' => '082100000006'],
        ];

        foreach ($students as $student) {
            $user = User::where('email', $student['email'])->firstOrFail();
            $class = Kelas::where('nama_kelas', $student['kelas'])->firstOrFail();

            Siswa::updateOrCreate(
                ['nis' => $student['nis']],
                [
                    'user_id' => $user->id,
                    'kelas_id' => $class->id,
                    'nama' => $student['nama'],
                    'alamat' => 'Jl. Pendidikan No. ' . substr($student['nis'], -1) . ', Bandung',
                    'nomor_telepon' => $student['telepon'],
                    'status' => 'aktif',
                ],
            );
        }
    }
}
