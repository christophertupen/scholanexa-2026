<?php

namespace Database\Seeders;

use App\Models\PengaturanWebsite;
use Illuminate\Database\Seeder;

class PengaturanWebsiteSeeder extends Seeder
{
    public function run(): void
    {
        PengaturanWebsite::updateOrCreate(
            ['id' => 1],
            [
                'nama_website' => 'ScholaNexa',
                'logo' => 'images/logo-scholanexa.png',
                'favicon' => 'images/favicon.png',
                'hero_title' => 'Sistem Informasi Sekolah Terpadu',
                'hero_subtitle' => 'Kelola akademik, absensi, nilai, dan pembayaran dalam satu platform.',
                'hero_image' => 'images/hero-scholanexa.jpg',
                'nomor_whatsapp' => '081200000000',
                'email' => 'info@scholanexa.test',
                'alamat' => 'Jl. Pendidikan No. 1, Bandung, Jawa Barat',
                'jam_operasional' => 'Senin - Jumat, 07.00 - 16.00 WIB',
            ],
        );
    }
}
