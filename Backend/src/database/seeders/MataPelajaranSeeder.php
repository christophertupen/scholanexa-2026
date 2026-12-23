<?php

namespace Database\Seeders;

use App\Models\MataPelajaran;
use Illuminate\Database\Seeder;

class MataPelajaranSeeder extends Seeder
{
    public function run(): void
    {
        $subjects = [
            ['kode_mapel' => 'BIN-01', 'nama_mapel' => 'Bahasa Indonesia', 'deskripsi' => 'Bahasa Indonesia wajib tingkat SMA.'],
            ['kode_mapel' => 'BIG-01', 'nama_mapel' => 'Bahasa Inggris', 'deskripsi' => 'Bahasa Inggris wajib tingkat SMA.'],
            ['kode_mapel' => 'PAI-01', 'nama_mapel' => 'Pendidikan Agama', 'deskripsi' => 'Pendidikan agama dan budi pekerti.'],
            ['kode_mapel' => 'PKN-01', 'nama_mapel' => 'Pendidikan Pancasila', 'deskripsi' => 'Pendidikan Pancasila dan kewarganegaraan.'],
            ['kode_mapel' => 'MAT-01', 'nama_mapel' => 'Matematika', 'deskripsi' => 'Matematika wajib tingkat SMA.'],
            ['kode_mapel' => 'SEJ-01', 'nama_mapel' => 'Sejarah', 'deskripsi' => 'Sejarah Indonesia dan dunia.'],
            ['kode_mapel' => 'PJOK-01', 'nama_mapel' => 'PJOK', 'deskripsi' => 'Pendidikan jasmani, olahraga, dan kesehatan.'],
            ['kode_mapel' => 'INF-01', 'nama_mapel' => 'Informatika', 'deskripsi' => 'Dasar pemrograman dan literasi digital.'],
            ['kode_mapel' => 'SENI-01', 'nama_mapel' => 'Seni Prakarya', 'deskripsi' => 'Seni budaya dan keterampilan prakarya.'],
            ['kode_mapel' => 'MULOK-01', 'nama_mapel' => 'Mulok', 'deskripsi' => 'Muatan lokal sesuai kebijakan sekolah.'],
        ];

        foreach ($subjects as $subject) {
            MataPelajaran::updateOrCreate(
                ['kode_mapel' => $subject['kode_mapel']],
                $subject,
            );
        }
    }
}
