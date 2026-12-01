<?php

use App\Models\BiayaSekolah;
use App\Models\Siswa;
use App\Models\Tagihan;
use App\Models\TahunAjaran;
use App\Services\TagihanService;
use Database\Seeders\BiayaSekolahSeeder;
use Database\Seeders\KelasSeeder;
use Database\Seeders\RoleSeeder;
use Database\Seeders\SiswaSeeder;
use Database\Seeders\TahunAjaranSeeder;
use Database\Seeders\UserSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;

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
