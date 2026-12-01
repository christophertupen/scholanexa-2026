<?php

namespace App\Services;

use App\Models\Guru;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;

class GuruAccountService
{
    /**
     * Buat akun user guru, profil guru, dan mata pelajaran yang diampu dalam satu transaksi.
     */
    public function create(array $data): Guru
    {
        $validated = Validator::make($data, [
            'nama' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email', 'max:255', 'unique:users,email'],
            'password' => ['required', 'string', 'min:8'],
            'nip' => ['required', 'string', 'max:30', 'unique:guru,nip'],
            'nomor_telepon' => ['required', 'string', 'max:20', 'unique:guru,nomor_telepon'],
            'alamat' => ['nullable', 'string'],
            'mata_pelajaran_ids' => ['nullable', 'array'],
            'mata_pelajaran_ids.*' => ['integer', 'exists:mata_pelajaran,id'],
        ])->validate();

        return DB::transaction(function () use ($validated): Guru {
            $user = new User;
            $user->name = $validated['nama'];
            $user->email = $validated['email'];
            $user->password = Hash::make($validated['password']);
            $user->role = 'guru';
            $user->is_active = true;
            $user->email_verified_at = now();
            $user->save();

            $guru = Guru::create([
                'user_id' => $user->id,
                'nip' => $validated['nip'],
                'nama' => $validated['nama'],
                'alamat' => $validated['alamat'] ?? null,
                'nomor_telepon' => $validated['nomor_telepon'],
            ]);

            $mapelIds = array_values(array_unique(array_filter($validated['mata_pelajaran_ids'] ?? [])));

            if ($mapelIds !== []) {
                $guru->mataPelajaran()->sync($mapelIds);
            }

            return $guru->refresh();
        });
    }
}
