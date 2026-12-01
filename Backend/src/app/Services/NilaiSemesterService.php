<?php

namespace App\Services;

use App\Models\NilaiSemester;
use App\Models\NilaiSemesterRiwayat;
use App\Models\User;
use Illuminate\Support\Facades\DB;

class NilaiSemesterService
{
    /**
     * Simpan nilai semester sekaligus catat perubahan ke tabel riwayat.
     */
    public function simpan(array $data, User $actor, ?NilaiSemester $nilaiSemester = null): NilaiSemester
    {
        return DB::transaction(function () use ($data, $actor, $nilaiSemester): NilaiSemester {
            $isNew = $nilaiSemester === null;
            $record = $nilaiSemester ?? new NilaiSemester;

            $before = $record->exists
                ? $record->only(array_keys($data))
                : [];

            $record->fill($data);
            $record->save();

            $after = $record->only(array_keys($data));
            $perubahan = [];

            foreach ($after as $key => $value) {
                $old = $before[$key] ?? null;

                if ((string) $old !== (string) $value) {
                    $perubahan[$key] = [
                        'lama' => $old,
                        'baru' => $value,
                    ];
                }
            }

            NilaiSemesterRiwayat::create([
                'nilai_semester_id' => $record->id,
                'diubah_oleh' => $actor->id,
                'aksi' => $isNew ? 'dibuat' : 'diubah',
                'perubahan' => $isNew ? ['data' => ['lama' => null, 'baru' => $after]] : $perubahan,
            ]);

            return $record->refresh();
        });
    }
}
