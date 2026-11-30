<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Tugas;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class TugasController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = Tugas::with(['guru', 'mata_pelajaran', 'kelas'])->latest();

        if ($request->filled('kelas_id')) {
            $query->where('kelas_id', $request->integer('kelas_id'));
        }

        return response()->json($query->paginate(20));
    }

    public function store(Request $request): JsonResponse
    {
        $tugas = Tugas::create($this->validated($request));

        return response()->json($tugas->load(['guru', 'mata_pelajaran', 'kelas']), 201);
    }

    public function show(Tugas $tugas): JsonResponse
    {
        return response()->json($tugas->load(['guru', 'mata_pelajaran', 'kelas', 'pengumpulanTugas.siswa']));
    }

    public function update(Request $request, Tugas $tugas): JsonResponse
    {
        $tugas->update($this->validated($request));

        return response()->json($tugas->load(['guru', 'mata_pelajaran', 'kelas']));
    }

    public function destroy(Tugas $tugas): JsonResponse
    {
        $tugas->delete();

        return response()->json(['message' => 'Tugas dihapus.']);
    }

    private function validated(Request $request): array
    {
        return $request->validate([
            'guru_id' => ['required', 'exists:guru,id'],
            'mata_pelajaran_id' => ['required', 'exists:mata_pelajaran,id'],
            'kelas_id' => ['required', 'exists:kelas,id'],
            'judul' => ['required', 'string', 'max:255'],
            'deskripsi' => ['nullable', 'string'],
            'file_path' => ['nullable', 'string', 'max:500'],
            'file_name' => ['nullable', 'string', 'max:255'],
            'deadline' => ['required', 'date'],
        ]);
    }
}
