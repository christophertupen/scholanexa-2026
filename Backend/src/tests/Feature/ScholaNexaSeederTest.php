<?php

use App\Models\Guru;
use App\Models\Kelas;
use App\Models\MataPelajaran;
use App\Models\NilaiSemester;
use App\Models\Siswa;
use App\Models\TahunAjaran;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Spatie\Permission\Models\Role;

uses(RefreshDatabase::class);

test('database seeder mengisi role, master data, dan data demo sesuai ERD', function (): void {
    $this->seed(DatabaseSeeder::class);

    expect(Role::pluck('name')->all())
        ->toContain('admin', 'akademik', 'guru', 'siswa', 'orang_tua');

    expect(TahunAjaran::where('is_active', true)->count())->toBe(1)
        ->and(MataPelajaran::count())->toBe(6)
        ->and(Kelas::count())->toBe(3)
        ->and(Guru::count())->toBe(3)
        ->and(Siswa::count())->toBe(8)
        ->and(User::where('role', 'admin')->count())->toBe(1)
        ->and(User::where('role', 'guru')->count())->toBe(3)
        ->and(User::where('role', 'siswa')->count())->toBe(6)
        ->and(User::where('role', 'orang_tua')->count())->toBe(2)
        ->and(NilaiSemester::count())->toBeGreaterThan(0);
});

test('akun admin seeder aktif dan memiliki role spatie admin', function (): void {
    $this->seed(DatabaseSeeder::class);

    $admin = User::where('email', 'admin@admin.com')->firstOrFail();

    expect($admin->is_active)->toBeTrue()
        ->and($admin->role)->toBe('admin')
        ->and($admin->hasRole('admin'))->toBeTrue();
});
