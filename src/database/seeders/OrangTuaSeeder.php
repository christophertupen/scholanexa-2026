<?php

namespace Database\Seeders;

use App\Models\OrangTua;
use App\Models\Siswa;
use App\Models\SiswaOrangTua;
use App\Models\User;
use Illuminate\Database\Seeder;

class OrangTuaSeeder extends Seeder
{
    public function run(): void
    {
        $parents = [
            [
                'email' => 'orangtua1@scholanexa.test',
                'nama' => 'Hendra Pratama',
                'nomor_telepon' => '083100000001',
                'siswa_nis' => '2026001',
            ],
            [
                'email' => 'orangtua2@scholanexa.test',
                'nama' => 'Indah Lestari',
                'nomor_telepon' => '083100000002',
                'siswa_nis' => '2026002',
            ],
        ];

        foreach ($parents as $parent) {
            $user = User::where('email', $parent['email'])->firstOrFail();
            $student = Siswa::where('nis', $parent['siswa_nis'])->firstOrFail();

            $orangTua = OrangTua::updateOrCreate(
                ['user_id' => $user->id],
                [
                    'nama' => $parent['nama'],
                    'nomor_telepon' => $parent['nomor_telepon'],
                ],
            );

            SiswaOrangTua::updateOrCreate(
                [
                    'siswa_id' => $student->id,
                    'orang_tua_id' => $orangTua->id,
                ],
                [
                    'status' => 'active',
                    'verified_at' => now(),
                    'verified_by' => User::where('role', 'admin')->first()?->id,
                    'linked_via' => 'nis',
                ],
            );
        }
    }
}
