<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Spatie\Permission\Models\Role;

class RoleSeeder extends Seeder
{
    /**
     * Role mengikuti enum users.role pada ERD.
     */
    public function run(): void
    {
        foreach (['admin', 'akademik', 'guru', 'siswa', 'orang_tua'] as $role) {
            Role::firstOrCreate([
                'name' => $role,
                'guard_name' => 'web',
            ]);
        }
    }
}
