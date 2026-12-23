<?php

namespace Database\Seeders;

use App\Models\BankSoal;
use App\Models\Guru;
use App\Models\MataPelajaran;
use Illuminate\Database\Seeder;

class BankSoalSeeder extends Seeder
{
    public function run(): void
    {
        $bankSoal = [
            ['nip' => '198001012005011001', 'mapel' => 'MAT-01', 'judul' => 'UTS Matematika Ganjil', 'deskripsi' => 'Kumpulan soal UTS Matematika semester ganjil.'],
            ['nip' => '198001012005011001', 'mapel' => 'INF-01', 'judul' => 'UTS Informatika Ganjil', 'deskripsi' => 'Soal UTS Informatika semester ganjil.'],
            ['nip' => '198502022010012002', 'mapel' => 'BIN-01', 'judul' => 'UTS Bahasa Indonesia Ganjil', 'deskripsi' => 'Soal UTS Bahasa Indonesia semester ganjil.'],
            ['nip' => '199003032015011003', 'mapel' => 'PAI-01', 'judul' => 'UTS Pendidikan Agama Ganjil', 'deskripsi' => 'Soal UTS Pendidikan Agama semester ganjil.'],
        ];

        foreach ($bankSoal as $item) {
            $teacher = Guru::where('nip', $item['nip'])->firstOrFail();
            $subject = MataPelajaran::where('kode_mapel', $item['mapel'])->firstOrFail();

            BankSoal::updateOrCreate(
                [
                    'guru_id' => $teacher->id,
                    'mata_pelajaran_id' => $subject->id,
                    'judul' => $item['judul'],
                ],
                [
                    'deskripsi' => $item['deskripsi'],
                    'file_path' => 'bank-soal/' . strtolower(str_replace(' ', '-', $item['judul'])) . '.pdf',
                ],
            );
        }
    }
}
