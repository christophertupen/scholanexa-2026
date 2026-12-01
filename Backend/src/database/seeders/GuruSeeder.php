<?php

namespace Database\Seeders;

use App\Models\Guru;
use App\Models\User;
use Illuminate\Database\Seeder;

class GuruSeeder extends Seeder
{
    public function run(): void
    {
        $teachers = [
            [
                'email' => 'guru1@scholanexa.test',
                'nip' => '198001012005011001',
                'nama' => 'Budi Santoso',
                'alamat' => 'Jl. Merdeka No. 10, Bandung',
                'nomor_telepon' => '081200000001',
            ],
            [
                'email' => 'guru2@scholanexa.test',
                'nip' => '198502022010012002',
                'nama' => 'Siti Aminah',
                'alamat' => 'Jl. Asia Afrika No. 21, Bandung',
                'nomor_telepon' => '081200000002',
            ],
            [
                'email' => 'guru3@scholanexa.test',
                'nip' => '199003032015011003',
                'nama' => 'Ahmad Fauzi',
                'alamat' => 'Jl. Sudirman No. 33, Bandung',
                'nomor_telepon' => '081200000003',
            ],
        ];

        foreach ($teachers as $teacher) {
            $user = User::where('email', $teacher['email'])->firstOrFail();

            Guru::updateOrCreate(
                ['nip' => $teacher['nip']],
                [
                    'user_id' => $user->id,
                    'nama' => $teacher['nama'],
                    'alamat' => $teacher['alamat'],
                    'nomor_telepon' => $teacher['nomor_telepon'],
                ],
            );
        }
    }
}
