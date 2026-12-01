<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\BankSoal;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class BankSoalController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = BankSoal::with(['guru', 'mata_pelajaran'])->latest();

        if ($request->filled('mata_pelajaran_id')) {
            $query->where('mata_pelajaran_id', $request->integer('mata_pelajaran_id'));
        }

        return response()->json($query->paginate(20));
    }

    public function store(Request $request): JsonResponse
    {
        $bankSoal = BankSoal::create($this->validated($request));

        return response()->json($bankSoal->load(['guru', 'mata_pelajaran']), 201);
    }

    public function show(BankSoal $bankSoal): JsonResponse
    {
        return response()->json($bankSoal->load(['guru', 'mata_pelajaran']));
    }

    public function update(Request $request, BankSoal $bankSoal): JsonResponse
    {
        $bankSoal->update($this->validated($request));

        return response()->json($bankSoal->load(['guru', 'mata_pelajaran']));
    }

    public function destroy(BankSoal $bankSoal): JsonResponse
    {
        $bankSoal->delete();

        return response()->json(['message' => 'Bank soal dihapus.']);
    }

    private function validated(Request $request): array
    {
        return $request->validate([
            'guru_id' => ['required', 'exists:guru,id'],
            'mata_pelajaran_id' => ['required', 'exists:mata_pelajaran,id'],
            'judul' => ['required', 'string', 'max:255'],
            'deskripsi' => ['required', 'string'],
            'file_path' => ['required', 'string', 'max:500'],
        ]);
    }
}
