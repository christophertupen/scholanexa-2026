<?php

namespace Database\Seeders;

use App\Models\MataPelajaran;
use Illuminate\Database\Seeder;

class MataPelajaranSeeder extends Seeder
{
    public function run(): void
    {
        $subjects = [
            ['kode_mapel' => 'MAT-01', 'nama_mapel' => 'Matematika', 'deskripsi' => 'Matematika wajib tingkat SMA.'],
            ['kode_mapel' => 'BIN-01', 'nama_mapel' => 'Bahasa Indonesia', 'deskripsi' => 'Bahasa Indonesia wajib tingkat SMA.'],
            ['kode_mapel' => 'BIG-01', 'nama_mapel' => 'Bahasa Inggris', 'deskripsi' => 'Bahasa Inggris wajib tingkat SMA.'],
            ['kode_mapel' => 'IPA-01', 'nama_mapel' => 'Ilmu Pengetahuan Alam', 'deskripsi' => 'Fisika, Kimia, dan Biologi dasar.'],
            ['kode_mapel' => 'IPS-01', 'nama_mapel' => 'Ilmu Pengetahuan Sosial', 'deskripsi' => 'Sejarah, Geografi, dan Ekonomi dasar.'],
            ['kode_mapel' => 'INF-01', 'nama_mapel' => 'Informatika', 'deskripsi' => 'Dasar pemrograman dan literasi digital.'],
        ];

        foreach ($subjects as $subject) {
            MataPelajaran::updateOrCreate(
                ['kode_mapel' => $subject['kode_mapel']],
                $subject,
            );
        }
    }
}
