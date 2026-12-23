<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

/**
 * Data awal minimal setelah data dummy dikosongkan.
 *
 * Yang dipertahankan hanya data referensi yang dibutuhkan agar aplikasi
 * bisa dipakai dari nol:
 * - role & permission,
 * - tahun ajaran,
 * - 10 mata pelajaran,
 * - kelas 10-A, 11-A, 12-A,
 * - pengaturan website.
 *
 * Tidak ada akun demo, jadwal, materi, tugas, nilai, absensi, tagihan,
 * bank soal, atau transaksi pembayaran.
 */
class DataAwalSeeder extends Seeder
{
    public function run(): void
    {
        $this->call([
            RoleSeeder::class,
            TahunAjaranSeeder::class,
            MataPelajaranSeeder::class,
            KelasSeeder::class,
            PengaturanWebsiteSeeder::class,
        ]);
    }
}
