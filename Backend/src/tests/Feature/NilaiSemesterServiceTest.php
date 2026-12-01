<?php

use App\Models\Guru;
use App\Models\Kelas;
use App\Models\MataPelajaran;
use App\Models\NilaiSemester;
use App\Models\NilaiSemesterRiwayat;
use App\Models\Siswa;
use App\Models\TahunAjaran;
use App\Models\User;
use App\Services\NilaiSemesterService;
use Database\Seeders\GuruMataPelajaranSeeder;
use Database\Seeders\GuruSeeder;
use Database\Seeders\KelasSeeder;
use Database\Seeders\MataPelajaranSeeder;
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
        MataPelajaranSeeder::class,
        KelasSeeder::class,
        GuruSeeder::class,
        SiswaSeeder::class,
        GuruMataPelajaranSeeder::class,
    ]);

    $this->actor = User::where('role', 'admin')->firstOrFail();
    $this->siswa = Siswa::firstOrFail();
    $this->kelas = Kelas::firstOrFail();
    $this->mapel = MataPelajaran::where('kode_mapel', 'MAT-01')->firstOrFail();
    $this->guru = Guru::where('nip', '198001012005011001')->firstOrFail();
    $this->tahunAjaran = TahunAjaran::where('is_active', true)->firstOrFail();
});

test('service mencatat riwayat dibuat saat nilai semester baru disimpan', function (): void {
    $service = app(NilaiSemesterService::class);

    $nilai = $service->simpan([
        'siswa_id' => $this->siswa->id,
        'mata_pelajaran_id' => $this->mapel->id,
        'guru_id' => $this->guru->id,
        'kelas_id' => $this->kelas->id,
        'tahun_ajaran_id' => $this->tahunAjaran->id,
        'semester' => 'ganjil',
        'nilai' => 80,
        'catatan_guru' => 'Baik.',
        'status_lulus' => 'lulus',
    ], $this->actor);

    expect($nilai)->toBeInstanceOf(NilaiSemester::class)
        ->and((float) $nilai->nilai)->toBe(80.0)
        ->and(NilaiSemesterRiwayat::where('nilai_semester_id', $nilai->id)->where('aksi', 'dibuat')->exists())->toBeTrue();
});

test('service mencatat perubahan nilai ke tabel riwayat', function (): void {
    $service = app(NilaiSemesterService::class);

    $nilai = $service->simpan([
        'siswa_id' => $this->siswa->id,
        'mata_pelajaran_id' => $this->mapel->id,
        'guru_id' => $this->guru->id,
        'kelas_id' => $this->kelas->id,
        'tahun_ajaran_id' => $this->tahunAjaran->id,
        'semester' => 'ganjil',
        'nilai' => 70,
        'status_lulus' => 'tidak_lulus',
    ], $this->actor);

    $service->simpan([
        'nilai' => 90,
        'status_lulus' => 'lulus',
    ], $this->actor, $nilai);

    $riwayat = NilaiSemesterRiwayat::where('nilai_semester_id', $nilai->id)
        ->where('aksi', 'diubah')
        ->latest('id')
        ->firstOrFail();

    expect((float) $nilai->refresh()->nilai)->toBe(90.0)
        ->and($riwayat->perubahan)->toHaveKey('nilai')
        ->and($riwayat->perubahan['nilai']['lama'])->toEqual(70)
        ->and($riwayat->perubahan['nilai']['baru'])->toEqual(90);
});
