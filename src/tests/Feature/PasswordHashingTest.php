<?php

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;

uses(RefreshDatabase::class);

test('password user baru di-hash argon2id satu kali', function (): void {
    expect(config('hashing.driver'))->toBe('argon2id');

    $user = User::create([
        'name' => 'Calon Pengguna',
        'email' => 'calon@scholanexa.test',
        'password' => Hash::make('password'),
        'role' => 'siswa',
        'is_active' => true,
    ]);

    $tersimpan = $user->getRawOriginal('password');

    expect($tersimpan)->toBe($user->password)
        ->and(Hash::info($tersimpan)['algoName'])->toBe('argon2id')
        ->and(Hash::check('password', $tersimpan))->toBeTrue();
});
