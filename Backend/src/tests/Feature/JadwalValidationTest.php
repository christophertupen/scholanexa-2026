<?php

use App\Filament\Admin\Resources\JadwalResource\Pages\CreateJadwal;
use App\Filament\Admin\Resources\JadwalResource\Pages\EditJadwal;
use App\Models\Guru;
use App\Models\Jadwal;
use App\Models\Kelas;
use App\Models\MataPelajaran;
use App\Models\User;
use App\Services\JadwalService;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Livewire\Livewire;

uses(RefreshDatabase::class);

test('jadwal seeder tidak memiliki bentrok kelas atau guru', function (): void {
    $this->seed(DatabaseSeeder::class);

    $service = app(JadwalService::class);

    foreach (Jadwal::all() as $jadwal) {
        expect($service->cekBentrok([
            'kelas_id' => $jadwal->kelas_id,
            'guru_id' => $jadwal->guru_id,
            'hari' => $jadwal->hari,
            'jam_mulai' => $jadwal->jam_mulai,
            'jam_selesai' => $jadwal->jam_selesai,
        ], $jadwal->id))->toBeNull();
    }
});

test('jadwal bentrok kelas ditolak saat create', function (): void {
    $this->seed(DatabaseSeeder::class);

    $this->actingAs(User::where('email', 'akademik@scholanexa.test')->firstOrFail());

    $kelas10A = Kelas::where('nama_kelas', '10-A')->firstOrFail();
    $guruLain = Guru::where('nip', '199003032015011003')->firstOrFail();
    $mapel = MataPelajaran::where('kode_mapel', 'PAI-01')->firstOrFail();

    $jumlahAwal = Jadwal::count();

    Livewire::test(CreateJadwal::class)
        ->set('data.kelas_id', $kelas10A->id)
        ->set('data.guru_id', $guruLain->id)
        ->set('data.mata_pelajaran_id', $mapel->id)
        ->set('data.hari', 'senin')
        ->set('data.jam_mulai', '07:15')
        ->set('data.jam_selesai', '08:15')
        ->set('data.ruang', 'R-999')
        ->call('create')
        ->assertNotified('Jadwal kelas bentrok dengan jadwal lain pada hari dan jam tersebut.');

    expect(Jadwal::count())->toBe($jumlahAwal);
});

test('jadwal bentrok guru ditolak saat create', function (): void {
    $this->seed(DatabaseSeeder::class);

    $this->actingAs(User::where('email', 'akademik@scholanexa.test')->firstOrFail());

    $kelas12A = Kelas::where('nama_kelas', '12-A')->firstOrFail();
    $guruSeninPagi = Guru::where('nip', '198001012005011001')->firstOrFail();
    $mapel = MataPelajaran::where('kode_mapel', 'MAT-01')->firstOrFail();

    $jumlahAwal = Jadwal::count();

    Livewire::test(CreateJadwal::class)
        ->set('data.kelas_id', $kelas12A->id)
        ->set('data.guru_id', $guruSeninPagi->id)
        ->set('data.mata_pelajaran_id', $mapel->id)
        ->set('data.hari', 'senin')
        ->set('data.jam_mulai', '07:30')
        ->set('data.jam_selesai', '08:30')
        ->set('data.ruang', 'R-301')
        ->call('create')
        ->assertNotified('Jadwal guru bentrok dengan jadwal lain pada hari dan jam tersebut.');

    expect(Jadwal::count())->toBe($jumlahAwal);
});

test('jadwal berurutan diperbolehkan dan tumpang tindih sebagian ditolak', function (): void {
    $this->seed(DatabaseSeeder::class);

    $this->actingAs(User::where('email', 'akademik@scholanexa.test')->firstOrFail());

    $kelas10A = Kelas::where('nama_kelas', '10-A')->firstOrFail();
    $guru = Guru::where('nip', '199003032015011003')->firstOrFail();
    $mapel = MataPelajaran::where('kode_mapel', 'PAI-01')->firstOrFail();

    // Di 10-A hari senin ada 07:00-08:30 dan 08:30-10:00; berurutan mulai 10:00 harus lolos.
    Livewire::test(CreateJadwal::class)
        ->set('data.kelas_id', $kelas10A->id)
        ->set('data.guru_id', $guru->id)
        ->set('data.mata_pelajaran_id', $mapel->id)
        ->set('data.hari', 'senin')
        ->set('data.jam_mulai', '10:00')
        ->set('data.jam_selesai', '11:30')
        ->set('data.ruang', 'R-101')
        ->call('create')
        ->assertHasNoFormErrors();

    expect(Jadwal::where('kelas_id', $kelas10A->id)->where('hari', 'senin')->where('jam_mulai', 'like', '10:00%')->exists())->toBeTrue();

    // Tumpang tindih sebagian dengan jadwal 10-A senin 08:30-10:00 (09:30-10:30) harus ditolak.
    $jumlahSebelum = Jadwal::count();

    Livewire::test(CreateJadwal::class)
        ->set('data.kelas_id', $kelas10A->id)
        ->set('data.guru_id', $guru->id)
        ->set('data.mata_pelajaran_id', $mapel->id)
        ->set('data.hari', 'senin')
        ->set('data.jam_mulai', '09:30')
        ->set('data.jam_selesai', '10:30')
        ->call('create')
        ->assertNotified('Jadwal kelas bentrok dengan jadwal lain pada hari dan jam tersebut.');

    expect(Jadwal::count())->toBe($jumlahSebelum);
});

test('edit jadwal mengabaikan diri sendiri dan menolak jam selesai <= jam mulai', function (): void {
    $this->seed(DatabaseSeeder::class);

    $this->actingAs(User::where('email', 'akademik@scholanexa.test')->firstOrFail());

    $jadwal = Jadwal::firstOrFail();

    Livewire::test(EditJadwal::class, ['record' => $jadwal->id])
        ->set('data.ruang', 'R-BARU')
        ->call('save')
        ->assertHasNoFormErrors();

    expect($jadwal->fresh()->ruang)->toBe('R-BARU');

    Livewire::test(EditJadwal::class, ['record' => $jadwal->id])
        ->set('data.jam_mulai', '09:00')
        ->set('data.jam_selesai', '09:00')
        ->call('save')
        ->assertNotified('Jam selesai harus lebih besar dari jam mulai.');

    Livewire::test(CreateJadwal::class)
        ->set('data.kelas_id', $jadwal->kelas_id)
        ->set('data.guru_id', $jadwal->guru_id)
        ->set('data.mata_pelajaran_id', $jadwal->mata_pelajaran_id)
        ->set('data.hari', 'sabtu')
        ->set('data.jam_mulai', '10:00')
        ->set('data.jam_selesai', '09:00')
        ->call('create')
        ->assertNotified('Jam selesai harus lebih besar dari jam mulai.');
});

test('guru mengisi jadwal cukup memilih mapel, kode mapel terisi, dan kelas', function (): void {
    $this->seed(DatabaseSeeder::class);

    $userGuru = User::where('email', 'guru1@scholanexa.test')->firstOrFail();
    $guru = Guru::where('user_id', $userGuru->id)->firstOrFail();

    $this->actingAs($userGuru);

    $kelas = Kelas::where('nama_kelas', '10-A')->firstOrFail();
    $mapel = MataPelajaran::where('kode_mapel', 'MAT-01')->firstOrFail();

    Livewire::test(CreateJadwal::class)
        ->assertFormFieldExists('kode_mapel')
        ->assertFormFieldIsHidden('guru_id')
        ->set('data.mata_pelajaran_id', $mapel->id)
        ->assertSet('data.kode_mapel', 'MAT-01')
        ->set('data.kelas_id', $kelas->id)
        ->set('data.hari', 'sabtu')
        ->set('data.jam_mulai', '07:00')
        ->set('data.jam_selesai', '08:30')
        ->set('data.ruang', 'R-101')
        ->call('create')
        ->assertHasNoFormErrors();

    expect(Jadwal::where('kelas_id', $kelas->id)
        ->where('guru_id', $guru->id)
        ->where('mata_pelajaran_id', $mapel->id)
        ->where('hari', 'sabtu')
        ->exists())->toBeTrue();
});

test('guru tidak bisa mengubah pemilik jadwal saat edit', function (): void {
    $this->seed(DatabaseSeeder::class);

    $userGuru = User::where('email', 'guru1@scholanexa.test')->firstOrFail();
    $guru = Guru::where('user_id', $userGuru->id)->firstOrFail();
    $jadwal = Jadwal::where('guru_id', $guru->id)->firstOrFail();
    $guruLain = Guru::where('id', '!=', $guru->id)->firstOrFail();

    $this->actingAs($userGuru);

    Livewire::test(EditJadwal::class, ['record' => $jadwal->id])
        ->assertFormFieldIsHidden('guru_id')
        ->set('data.guru_id', $guruLain->id)
        ->set('data.ruang', 'R-GURU')
        ->call('save')
        ->assertHasNoFormErrors();

    expect($jadwal->fresh()->guru_id)->toBe($guru->id)
        ->and($jadwal->fresh()->ruang)->toBe('R-GURU');
});

test('akademik tetap memilih guru dan kode mapel terisi otomatis', function (): void {
    $this->seed(DatabaseSeeder::class);

    $this->actingAs(User::where('email', 'akademik@scholanexa.test')->firstOrFail());

    $mapel = MataPelajaran::where('kode_mapel', 'SEJ-01')->firstOrFail();

    Livewire::test(CreateJadwal::class)
        ->assertFormFieldIsVisible('guru_id')
        ->set('data.mata_pelajaran_id', $mapel->id)
        ->assertSet('data.kode_mapel', 'SEJ-01');
});
