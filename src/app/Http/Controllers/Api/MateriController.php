<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Materi;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class MateriController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = Materi::with(['guru', 'mata_pelajaran', 'kelas'])->latest();

        if ($request->filled('kelas_id')) {
            $query->where('kelas_id', $request->integer('kelas_id'));
        }

        if ($request->filled('mata_pelajaran_id')) {
            $query->where('mata_pelajaran_id', $request->integer('mata_pelajaran_id'));
        }

        return response()->json($query->paginate(20));
    }

    public function store(Request $request): JsonResponse
    {
        $materi = Materi::create($this->validated($request));

        return response()->json($materi->load(['guru', 'mata_pelajaran', 'kelas']), 201);
    }

    public function show(Materi $materi): JsonResponse
    {
        return response()->json($materi->load(['guru', 'mata_pelajaran', 'kelas']));
    }

    public function update(Request $request, Materi $materi): JsonResponse
    {
        $materi->update($this->validated($request));

        return response()->json($materi->load(['guru', 'mata_pelajaran', 'kelas']));
    }

    public function destroy(Materi $materi): JsonResponse
    {
        $materi->delete();

        return response()->json(['message' => 'Materi dihapus.']);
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
        ]);
    }
}
