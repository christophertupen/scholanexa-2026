<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\NilaiSemester;
use App\Services\NilaiSemesterService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class NilaiSemesterController extends Controller
{
    public function __construct(private readonly NilaiSemesterService $service) {}

    public function index(Request $request): JsonResponse
    {
        $query = NilaiSemester::with(['siswa', 'mata_pelajaran', 'guru', 'kelas', 'tahun_ajaran'])->latest();

        if ($request->filled('siswa_id')) {
            $query->where('siswa_id', $request->integer('siswa_id'));
        }

        if ($request->filled('tahun_ajaran_id')) {
            $query->where('tahun_ajaran_id', $request->integer('tahun_ajaran_id'));
        }

        return response()->json($query->paginate(20));
    }

    public function store(Request $request): JsonResponse
    {
        $nilai = $this->service->simpan($this->validated($request), $request->user());

        return response()->json($nilai->load('riwayat'), 201);
    }

    public function show(NilaiSemester $nilaiSemester): JsonResponse
    {
        return response()->json($nilaiSemester->load(['siswa', 'mata_pelajaran', 'guru', 'kelas', 'tahun_ajaran', 'riwayat']));
    }

    public function update(Request $request, NilaiSemester $nilaiSemester): JsonResponse
    {
        $nilai = $this->service->simpan($this->validated($request), $request->user(), $nilaiSemester);

        return response()->json($nilai->load('riwayat'));
    }

    public function destroy(NilaiSemester $nilaiSemester): JsonResponse
    {
        $nilaiSemester->delete();

        return response()->json(['message' => 'Nilai semester dihapus.']);
    }

    private function validated(Request $request): array
    {
        return $request->validate([
            'siswa_id' => ['required', 'exists:siswa,id'],
            'mata_pelajaran_id' => ['required', 'exists:mata_pelajaran,id'],
            'guru_id' => ['required', 'exists:guru,id'],
            'kelas_id' => ['required', 'exists:kelas,id'],
            'tahun_ajaran_id' => ['required', 'exists:tahun_ajaran,id'],
            'semester' => ['required', 'in:ganjil,genap'],
            'nilai' => ['required', 'numeric', 'between:0,100'],
            'catatan_guru' => ['nullable', 'string'],
            'status_lulus' => ['nullable', 'in:lulus,tidak_lulus'],
        ]);
    }
}
