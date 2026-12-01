<?php

use App\Filament\Admin\Resources\GuruResource\Pages\CreateGuru;
use App\Filament\Admin\Resources\GuruResource\Pages\EditGuru;
use App\Models\Guru;
use App\Models\MataPelajaran;
use App\Models\User;
use App\Services\GuruAccountService;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;
use Livewire\Livewire;

uses(RefreshDatabase::class);

test('create guru membuat user, profil guru, dan mapel dalam satu transaksi dengan password argon2id', function (): void {
    $this->seed(DatabaseSeeder::class);

    $this->actingAs(User::where('email', 'akademik@scholanexa.test')->firstOrFail());

    $mapelIds = MataPelajaran::query()->take(2)->pluck('id')->all();

    Livewire::test(CreateGuru::class)
        ->set('data.email', 'guru.baru@scholanexa.test')
        ->set('data.password', 'rahasia123')
        ->set('data.nip', '199901012026011099')
        ->set('data.nama', 'Guru Baru Uji')
        ->set('data.nomor_telepon', '081299998888')
        ->set('data.alamat', 'Jl. Pendidikan No. 1')
        ->set('data.mata_pelajaran_ids', $mapelIds)
        ->call('create')
        ->assertHasNoFormErrors();

    $user = User::where('email', 'guru.baru@scholanexa.test')->firstOrFail();
    $guru = Guru::where('user_id', $user->id)->firstOrFail();

    expect($user->name)->toBe('Guru Baru Uji')
        ->and($user->role)->toBe('guru')
        ->and($user->is_active)->toBeTrue()
        ->and($user->email_verified_at)->not->toBeNull()
        ->and($user->hasRole('guru'))->toBeTrue()
        ->and(Hash::info($user->getRawOriginal('password'))['algoName'])->toBe('argon2id')
        ->and(Hash::check('rahasia123', $user->getRawOriginal('password')))->toBeTrue()
        ->and(Auth::validate(['email' => 'guru.baru@scholanexa.test', 'password' => 'rahasia123']))->toBeTrue()
        ->and($guru->nip)->toBe('199901012026011099')
        ->and($guru->nama)->toBe('Guru Baru Uji')
        ->and($guru->nomor_telepon)->toBe('081299998888')
        ->and($guru->alamat)->toBe('Jl. Pendidikan No. 1')
        ->and($guru->mataPelajaran()->pluck('mata_pelajaran.id')->sort()->values()->all())
        ->toBe(collect($mapelIds)->sort()->values()->all());

    Livewire::test(EditGuru::class, ['record' => $guru->id])
        ->assertFormFieldIsHidden('email')
        ->assertFormFieldIsHidden('password');
});

test('create guru menolak email duplikat dan tidak meninggalkan data yatim', function (): void {
    $this->seed(DatabaseSeeder::class);

    $this->actingAs(User::where('email', 'akademik@scholanexa.test')->firstOrFail());

    $jumlahUserAwal = User::count();
    $jumlahGuruAwal = Guru::count();

    Livewire::test(CreateGuru::class)
        ->set('data.email', 'guru1@scholanexa.test')
        ->set('data.password', 'rahasia123')
        ->set('data.nip', '199901012026011088')
        ->set('data.nama', 'Guru Duplikat')
        ->set('data.nomor_telepon', '081299997777')
        ->call('create')
        ->assertHasFormErrors(['email' => 'unique']);

    expect(fn () => app(GuruAccountService::class)->create([
        'email' => 'guru1@scholanexa.test',
        'password' => 'rahasia123',
        'nip' => '199901012026011088',
        'nama' => 'Guru Duplikat',
        'nomor_telepon' => '081299997777',
    ]))->toThrow(ValidationException::class);

    expect(User::count())->toBe($jumlahUserAwal)
        ->and(Guru::count())->toBe($jumlahGuruAwal);
});
