<?php

use App\Models\Absensi;
use App\Models\BankSoal;
use App\Models\Guru;
use App\Models\Kelas;
use App\Models\MataPelajaran;
use App\Models\Materi;
use App\Models\NilaiSemester;
use App\Models\PengumpulanTugas;
use App\Models\Siswa;
use App\Models\Tagihan;
use App\Models\TahunAjaran;
use App\Models\TransaksiPembayaran;
use App\Models\Tugas;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;

uses(RefreshDatabase::class);

beforeEach(function (): void {
    $this->seed(DatabaseSeeder::class);

    $this->admin = User::where('email', 'admin@admin.com')->firstOrFail();
    $this->siswa = Siswa::firstOrFail();
    $this->guru = Guru::firstOrFail();
    $this->mapel = MataPelajaran::where('kode_mapel', 'MAT-01')->firstOrFail();
    $this->kelas = Kelas::firstOrFail();
    $this->tahunAjaran = TahunAjaran::where('is_active', true)->firstOrFail();

    $this->actingAs($this->admin);
});

test('semua endpoint show api dapat merespons dengan benar', function (): void {
    $endpoints = [
        '/api/materi/' . Materi::firstOrFail()->id,
        '/api/tugas/' . Tugas::firstOrFail()->id,
        '/api/pengumpulan-tugas/' . PengumpulanTugas::firstOrFail()->id,
        '/api/bank-soal/' . BankSoal::firstOrFail()->id,
        '/api/nilai-semester/' . NilaiSemester::firstOrFail()->id,
        '/api/absensi/' . Absensi::firstOrFail()->id,
        '/api/tagihan/' . Tagihan::firstOrFail()->id,
    ];

    foreach ($endpoints as $endpoint) {
        $this->getJson($endpoint)->assertOk();
    }
});

test('api nilai semester menyimpan nilai dan riwayat', function (): void {
    $response = $this->postJson('/api/nilai-semester', [
        'siswa_id' => $this->siswa->id,
        'mata_pelajaran_id' => $this->mapel->id,
        'guru_id' => $this->guru->id,
        'kelas_id' => $this->kelas->id,
        'tahun_ajaran_id' => $this->tahunAjaran->id,
        'semester' => 'genap',
        'nilai' => 88,
        'status_lulus' => 'lulus',
    ]);

    $response->assertCreated();
    expect(NilaiSemester::where('semester', 'genap')->where('nilai', 88)->exists())->toBeTrue();
});

test('siswa tidak dapat mengakses api akademik dan keuangan', function (): void {
    $siswa = User::where('role', 'siswa')->firstOrFail();

    $this->actingAs($siswa)->getJson('/api/nilai-semester')->assertForbidden();
    $this->actingAs($siswa)->getJson('/api/tagihan')->assertForbidden();
});

test('guru dapat mengakses api akademik tetapi tidak keuangan', function (): void {
    $guru = User::where('role', 'guru')->firstOrFail();

    $this->actingAs($guru)->getJson('/api/materi')->assertOk();
    $this->actingAs($guru)->getJson('/api/tagihan')->assertForbidden();
});

test('api tagihan dan pembayaran menandai tagihan lunas', function (): void {
    $tagihan = Tagihan::where('status', 'belum')->firstOrFail();
    $orangTua = $tagihan->siswa->orangTua()->firstOrFail();

    $response = $this->postJson('/api/pembayaran', [
        'tagihan_id' => $tagihan->id,
        'orang_tua_id' => $orangTua->id,
        'gross_amount' => $tagihan->nominal,
        'transaction_status' => 'settlement',
    ]);

    $response->assertCreated();
    expect($tagihan->refresh()->status)->toBe('lunas')
        ->and(TransaksiPembayaran::where('tagihan_id', $tagihan->id)->exists())->toBeTrue();
});
