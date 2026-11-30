<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class UserSeeder extends Seeder
{
    /**
     * Akun awal untuk setiap role pada ERD.
     * Password semua akun demo: "password".
     */
    public function run(): void
    {
        $users = [
            ['name' => 'Admin Sekolah', 'email' => 'admin@admin.com', 'role' => 'admin'],
            ['name' => 'Wakil Kurikulum', 'email' => 'akademik@scholanexa.test', 'role' => 'akademik'],
            ['name' => 'Budi Santoso', 'email' => 'guru1@scholanexa.test', 'role' => 'guru'],
            ['name' => 'Siti Aminah', 'email' => 'guru2@scholanexa.test', 'role' => 'guru'],
            ['name' => 'Ahmad Fauzi', 'email' => 'guru3@scholanexa.test', 'role' => 'guru'],
            ['name' => 'Andi Pratama', 'email' => 'siswa1@scholanexa.test', 'role' => 'siswa'],
            ['name' => 'Bunga Lestari', 'email' => 'siswa2@scholanexa.test', 'role' => 'siswa'],
            ['name' => 'Citra Dewi', 'email' => 'siswa3@scholanexa.test', 'role' => 'siswa'],
            ['name' => 'Dimas Saputra', 'email' => 'siswa4@scholanexa.test', 'role' => 'siswa'],
            ['name' => 'Eka Putri', 'email' => 'siswa5@scholanexa.test', 'role' => 'siswa'],
            ['name' => 'Fajar Nugroho', 'email' => 'siswa6@scholanexa.test', 'role' => 'siswa'],
            ['name' => 'Hendra Pratama', 'email' => 'orangtua1@scholanexa.test', 'role' => 'orang_tua'],
            ['name' => 'Indah Lestari', 'email' => 'orangtua2@scholanexa.test', 'role' => 'orang_tua'],
        ];

        foreach ($users as $data) {
            $user = User::firstOrCreate(
                ['email' => $data['email']],
                [
                    'name' => $data['name'],
                    'password' => Hash::make('password'),
                    'role' => $data['role'],
                    'is_active' => true,
                    'email_verified_at' => now(),
                ],
            );

            $user->forceFill([
                'name' => $data['name'],
                'role' => $data['role'],
                'is_active' => true,
                'email_verified_at' => $user->email_verified_at ?? now(),
            ])->save();

            $user->syncRoles([$data['role']]);
        }
    }
}
