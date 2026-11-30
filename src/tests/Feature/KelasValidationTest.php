<?php

use App\Filament\Admin\Resources\KelasResource\Pages\CreateKelas;
use App\Models\TahunAjaran;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Livewire\Livewire;

uses(RefreshDatabase::class);

test('nama kelas duplikat pada tahun ajaran yang sama ditolak', function (): void {
    $this->seed(DatabaseSeeder::class);

    $tahunAjaran = TahunAjaran::where('is_active', true)->firstOrFail();

    $this->actingAs(User::where('email', 'admin@admin.com')->firstOrFail());

    Livewire::test(CreateKelas::class)
        ->set('data.tahun_ajaran_id', $tahunAjaran->id)
        ->set('data.tingkat', 10)
        ->set('data.nama_kelas', '10-A')
        ->call('create')
        ->assertHasFormErrors(['nama_kelas' => 'unique']);
});

test('nama kelas yang sama diperbolehkan pada tahun ajaran berbeda', function (): void {
    $this->seed(DatabaseSeeder::class);

    $tahunAjaran = TahunAjaran::where('is_active', false)->firstOrFail();

    $this->actingAs(User::where('email', 'admin@admin.com')->firstOrFail());

    Livewire::test(CreateKelas::class)
        ->set('data.tahun_ajaran_id', $tahunAjaran->id)
        ->set('data.tingkat', 10)
        ->set('data.nama_kelas', '10-A')
        ->call('create')
        ->assertHasNoFormErrors();
});
