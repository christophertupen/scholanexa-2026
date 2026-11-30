<?php

namespace Database\Seeders;

// use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    /**
     * Seed the application's database.
     */
    public function run(): void
    {
        $this->call([
            RoleSeeder::class,
            UserSeeder::class,
            TahunAjaranSeeder::class,
            MataPelajaranSeeder::class,
            KelasSeeder::class,
            GuruSeeder::class,
            SiswaSeeder::class,
            SiswaTanpaAkunSeeder::class,
            OrangTuaSeeder::class,
            GuruMataPelajaranSeeder::class,
            JadwalSeeder::class,
            BiayaSekolahSeeder::class,
            TagihanSeeder::class,
            PengaturanWebsiteSeeder::class,
            MateriSeeder::class,
            TugasSeeder::class,
            PengumpulanTugasSeeder::class,
            NilaiSemesterSeeder::class,
            AbsensiSeeder::class,
            BankSoalSeeder::class,
        ]);
    }
}
