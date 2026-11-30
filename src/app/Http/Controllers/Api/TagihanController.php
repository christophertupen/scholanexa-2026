<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Siswa;
use App\Models\Tagihan;
use App\Services\TagihanService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class TagihanController extends Controller
{
    public function __construct(private readonly TagihanService $service) {}

    public function index(Request $request): JsonResponse
    {
        $query = Tagihan::with(['siswa.kelas', 'transaksiPembayaran'])->latest();

        if ($request->filled('siswa_id')) {
            $query->where('siswa_id', $request->integer('siswa_id'));
        }

        if ($request->filled('status')) {
            $query->where('status', $request->string('status'));
        }

        return response()->json($query->paginate(20));
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'siswa_id' => ['required', 'exists:siswa,id'],
            'jenis' => ['required', 'in:spp,buku,seragam'],
            'periode' => ['nullable', 'string', 'max:7'],
        ]);

        $tagihan = $this->service->generate(
            Siswa::findOrFail($data['siswa_id']),
            $data['jenis'],
            $data['periode'] ?? null,
        );

        return response()->json($tagihan->load('siswa.kelas'), 201);
    }

    public function show(Tagihan $tagihan): JsonResponse
    {
        return response()->json($tagihan->load(['siswa.kelas', 'transaksiPembayaran.orang_tua', 'dioverrideOleh']));
    }

    public function update(Request $request, Tagihan $tagihan): JsonResponse
    {
        $data = $request->validate([
            'status' => ['required', 'in:belum,lunas'],
            'override_alasan' => ['nullable', 'string'],
        ]);

        $tagihan->update([
            'status' => $data['status'],
            'paid_at' => $data['status'] === 'lunas' ? now() : null,
            'dioverride_oleh' => $request->user()->id,
            'override_at' => now(),
            'override_alasan' => $data['override_alasan'] ?? null,
        ]);

        return response()->json($tagihan->load('siswa.kelas'));
    }

    public function destroy(Tagihan $tagihan): JsonResponse
    {
        $tagihan->delete();

        return response()->json(['message' => 'Tagihan dihapus.']);
    }
}
