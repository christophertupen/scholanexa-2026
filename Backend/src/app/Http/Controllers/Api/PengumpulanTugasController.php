<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\PengumpulanTugas;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PengumpulanTugasController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = PengumpulanTugas::with(['tugas', 'siswa', 'dinilaiOleh'])->latest();

        if ($request->filled('tugas_id')) {
            $query->where('tugas_id', $request->integer('tugas_id'));
        }

        if ($request->filled('siswa_id')) {
            $query->where('siswa_id', $request->integer('siswa_id'));
        }

        return response()->json($query->paginate(20));
    }

    public function store(Request $request): JsonResponse
    {
        PengumpulanTugas::updateOrCreate(
            [
                'tugas_id' => $request->integer('tugas_id'),
                'siswa_id' => $request->integer('siswa_id'),
            ],
            $this->validated($request),
        );

        return response()->json(['message' => 'Pengumpulan tugas disimpan.']);
    }

    public function show(PengumpulanTugas $pengumpulanTugas): JsonResponse
    {
        return response()->json($pengumpulanTugas->load(['tugas', 'siswa', 'dinilaiOleh']));
    }

    public function update(Request $request, PengumpulanTugas $pengumpulanTugas): JsonResponse
    {
        $pengumpulanTugas->update($this->validated($request));

        return response()->json($pengumpulanTugas->load(['tugas', 'siswa', 'dinilaiOleh']));
    }

    public function destroy(PengumpulanTugas $pengumpulanTugas): JsonResponse
    {
        $pengumpulanTugas->delete();

        return response()->json(['message' => 'Pengumpulan tugas dihapus.']);
    }

    private function validated(Request $request): array
    {
        return $request->validate([
            'tugas_id' => ['required', 'exists:tugas,id'],
            'siswa_id' => ['required', 'exists:siswa,id'],
            'file_jawaban' => ['required', 'string', 'max:500'],
            'file_name' => ['nullable', 'string', 'max:255'],
            'waktu_kumpul' => ['required', 'date'],
            'status' => ['required', 'in:dikumpulkan,terlambat,dinilai'],
            'nilai' => ['nullable', 'numeric', 'between:0,100'],
            'catatan_guru' => ['nullable', 'string'],
            'dinilai_oleh' => ['nullable', 'exists:users,id'],
            'dinilai_at' => ['nullable', 'date'],
        ]);
    }
}
