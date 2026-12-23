<?php

use App\Models\BiayaSekolah;
use App\Models\Siswa;
use App\Models\Tagihan;
use App\Models\TahunAjaran;
use App\Models\User;
use App\Services\TagihanService;
use Database\Seeders\BiayaSekolahSeeder;
use Database\Seeders\KelasSeeder;
use Database\Seeders\RoleSeeder;
use Database\Seeders\SiswaSeeder;
use Database\Seeders\TahunAjaranSeeder;
use Database\Seeders\UserSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Livewire\Livewire;

uses(RefreshDatabase::class);

beforeEach(function (): void {
    $this->seed([
        RoleSeeder::class,
        UserSeeder::class,
        TahunAjaranSeeder::class,
        KelasSeeder::class,
        SiswaSeeder::class,
        BiayaSekolahSeeder::class,
    ]);

    $this->siswa = Siswa::with('kelas')->firstOrFail();
    $this->tahunAjaran = TahunAjaran::where('is_active', true)->firstOrFail();
});

test('service membuat tagihan dari biaya sekolah sesuai tingkat siswa', function (): void {
    $service = app(TagihanService::class);
    $tagihan = $service->generate($this->siswa, 'spp', '2026-11', $this->tahunAjaran);

    $biaya = BiayaSekolah::where([
        'tahun_ajaran_id' => $this->tahunAjaran->id,
        'tingkat' => $this->siswa->kelas->tingkat,
        'jenis' => 'spp',
    ])->firstOrFail();

    expect($tagihan)->toBeInstanceOf(Tagihan::class)
        ->and($tagihan->nominal)->toBe($biaya->nominal)
        ->and($tagihan->status)->toBe('belum')
        ->and($tagihan->periode)->toBe('2026-11');
});

test('service tidak membuat tagihan ganda untuk kombinasi yang sama', function (): void {
    $service = app(TagihanService::class);

    $service->generate($this->siswa, 'spp', '2026-11', $this->tahunAjaran);
    $service->generate($this->siswa, 'spp', '2026-11', $this->tahunAjaran);

    expect(Tagihan::where([
        'siswa_id' => $this->siswa->id,
        'jenis' => 'spp',
        'periode' => '2026-11',
    ])->count())->toBe(1);
});

test('service menolak periode yang melebihi format YYYY-MM', function (): void {
    $service = app(TagihanService::class);

    expect(fn () => $service->generate($this->siswa, 'buku', '2024/2026', $this->tahunAjaran))
        ->toThrow(InvalidArgumentException::class);
});

test('form admin tagihan menolak periode tidak valid dan menerima YYYY-MM', function (): void {
    $this->seed(\Database\Seeders\DatabaseSeeder::class);

    $this->actingAs(User::where('email', 'admin@admin.com')->firstOrFail());

    $siswa = Siswa::with('kelas')->firstOrFail();
    $jumlahAwal = Tagihan::count();

    Livewire::test(\App\Filament\Admin\Resources\TagihanResource\Pages\CreateTagihan::class)
        ->assertSet('data.status', 'belum')
        ->set('data.siswa_id', $siswa->id)
        ->set('data.jenis', 'buku')
        ->set('data.periode', '2024/2026')
        ->set('data.nominal', 100000)
        ->set('data.jatuh_tempo', now()->addDays(10)->toDateString())
        ->call('create')
        ->assertHasFormErrors(['periode']);

    expect(Tagihan::count())->toBe($jumlahAwal);

    Livewire::test(\App\Filament\Admin\Resources\TagihanResource\Pages\CreateTagihan::class)
        ->set('data.siswa_id', $siswa->id)
        ->set('data.jenis', 'buku')
        ->set('data.periode', '2026-11')
        ->set('data.nominal', 100000)
        ->set('data.jatuh_tempo', now()->addDays(10)->toDateString())
        ->call('create')
        ->assertHasNoFormErrors();

    expect(Tagihan::where([
        'siswa_id' => $siswa->id,
        'jenis' => 'buku',
        'periode' => '2026-11',
    ])->count())->toBe(1);
});
