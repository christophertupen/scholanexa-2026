<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        if (DB::getDriverName() !== 'pgsql') {
            return;
        }

        DB::statement('ALTER TABLE siswa ALTER COLUMN kelas_id DROP NOT NULL');
        DB::statement('ALTER TABLE siswa_orang_tua DROP CONSTRAINT IF EXISTS siswa_orang_tua_linked_via_check');
        DB::statement("ALTER TABLE siswa_orang_tua ADD CONSTRAINT siswa_orang_tua_linked_via_check CHECK (linked_via IN ('nis', 'manual', 'google'))");

        // Iterasi 25: dua siswa contoh dari DataAwalSeeder lama dihapus.
        // Hanya hapus bila belum pernah diklaim akun dan tidak punya data turunan.
        $sampleNis = ['2026999001', '2026999002'];
        $dependentTables = [
            'siswa_orang_tua',
            'pengumpulan_tugas',
            'nilai_semester',
            'absensi',
            'tagihan',
        ];

        $query = DB::table('siswa')
            ->whereIn('nis', $sampleNis)
            ->whereNull('user_id');

        foreach ($dependentTables as $table) {
            $query->whereNotExists(function ($subquery) use ($table): void {
                $subquery->select(DB::raw(1))
                    ->from($table)
                    ->whereColumn($table . '.siswa_id', 'siswa.id');
            });
        }

        $query->delete();
    }

    public function down(): void
    {
        if (DB::getDriverName() !== 'pgsql') {
            return;
        }

        DB::statement("UPDATE siswa_orang_tua SET linked_via = 'manual' WHERE linked_via = 'google'");
        DB::statement('ALTER TABLE siswa_orang_tua DROP CONSTRAINT IF EXISTS siswa_orang_tua_linked_via_check');
        DB::statement("ALTER TABLE siswa_orang_tua ADD CONSTRAINT siswa_orang_tua_linked_via_check CHECK (linked_via IN ('nis', 'manual'))");
        DB::statement('ALTER TABLE siswa ALTER COLUMN kelas_id SET NOT NULL');
    }
};
