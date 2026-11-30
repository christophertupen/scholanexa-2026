<?php

use App\Filament\Admin\Resources\EmailOtpResource\Pages\ListEmailOtp;
use App\Models\EmailOtp;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;

uses(RefreshDatabase::class);

test('guru hanya dapat membuka resource akademik', function (): void {
    $this->seed(DatabaseSeeder::class);

    $guru = User::where('role', 'guru')->firstOrFail();

    $this->actingAs($guru);

    $this->get('/admin/materis')->assertOk();
    $this->get('/admin/nilai-semesters')->assertOk();
    $this->get('/admin/users')->assertForbidden();
});

test('siswa tidak dapat masuk ke panel admin', function (): void {
    $this->seed(DatabaseSeeder::class);

    $siswa = User::where('role', 'siswa')->firstOrFail();

    $this->actingAs($siswa)->get('/admin')->assertForbidden();
});

test('semua resource filament dapat dibuka oleh admin', function (): void {
    $this->seed(DatabaseSeeder::class);

    $admin = User::where('email', 'admin@admin.com')->firstOrFail();

    $resources = [
        'absensis',
        'bank-soals',
        'biaya-sekolahs',
        'email-otps',
        'guru-mata-pelajarans',
        'gurus',
        'jadwals',
        'kelas',
        'mata-pelajarans',
        'materis',
        'nilai-semester-riwayats',
        'nilai-semesters',
        'orang-tuas',
        'pengaturan-websites',
        'pengumpulan-tugas',
        'siswa-orang-tuas',
        'siswas',
        'tagihans',
        'tahun-ajarans',
        'transaksi-pembayarans',
        'tugas',
        'users',
    ];

    $this->actingAs($admin);

    $readOnly = ['nilai-semester-riwayats', 'email-otps'];

    foreach ($resources as $resource) {
        $this->get('/admin/' . $resource)->assertOk();

        if (! in_array($resource, $readOnly, true)) {
            $this->get('/admin/' . $resource . '/create')->assertOk();
        }
    }

    $this->get('/admin/email-otps')->assertOk();
    $this->get('/admin/email-otps/create')->assertNotFound();
});

test('akademik tidak dapat membuka index email otp', function (): void {
    $this->seed(DatabaseSeeder::class);

    $akademik = User::where('role', 'akademik')->firstOrFail();

    $this->actingAs($akademik)->get('/admin/email-otps')->assertForbidden();
});

test('tabel email otp tidak menampilkan code_hash dan punya kolom status', function (): void {
    $this->seed(DatabaseSeeder::class);

    $this->actingAs(User::where('email', 'admin@admin.com')->firstOrFail());

    $user = User::where('role', 'siswa')->firstOrFail();

    $menunggu = EmailOtp::create([
        'user_id' => $user->id,
        'purpose' => 'registrasi',
        'email_target' => $user->email,
        'code_hash' => Hash::make('123456'),
        'expires_at' => now()->addMinutes(5),
    ]);

    $kedaluwarsa = EmailOtp::create([
        'user_id' => $user->id,
        'purpose' => 'registrasi',
        'email_target' => $user->email,
        'code_hash' => Hash::make('123456'),
        'expires_at' => now()->subMinute(),
    ]);

    $terpakai = EmailOtp::create([
        'user_id' => $user->id,
        'purpose' => 'registrasi',
        'email_target' => $user->email,
        'code_hash' => Hash::make('123456'),
        'expires_at' => now()->addMinutes(5),
        'consumed_at' => now(),
    ]);

    Livewire::test(ListEmailOtp::class)
        ->assertTableColumnExists('status')
        ->assertTableColumnDoesNotExist('code_hash')
        ->assertTableColumnStateSet('status', 'Menunggu', record: $menunggu)
        ->assertTableColumnStateSet('status', 'Kedaluwarsa', record: $kedaluwarsa)
        ->assertTableColumnStateSet('status', 'Terpakai', record: $terpakai);
});
