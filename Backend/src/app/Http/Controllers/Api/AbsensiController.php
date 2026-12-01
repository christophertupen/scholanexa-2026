<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Absensi;
use App\Models\Jadwal;
use App\Services\AbsensiService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AbsensiController extends Controller
{
    public function __construct(private readonly AbsensiService $service) {}

    public function index(Request $request): JsonResponse
    {
        $query = Absensi::with(['jadwal.kelas', 'jadwal.mata_pelajaran', 'siswa', 'guru'])->latest('tanggal');

        if ($request->filled('jadwal_id')) {
            $query->where('jadwal_id', $request->integer('jadwal_id'));
        }

        if ($request->filled('tanggal')) {
            $query->whereDate('tanggal', $request->date('tanggal'));
        }

        return response()->json($query->paginate(50));
    }

    public function store(Request $request): JsonResponse
    {
        $absensi = $this->service->catat($this->validated($request));

        return response()->json($absensi->load(['siswa', 'jadwal']), 201);
    }

    public function bulk(Request $request): JsonResponse
    {
        $data = $request->validate([
            'jadwal_id' => ['required', 'exists:jadwal,id'],
            'tanggal' => ['required', 'date'],
            'items' => ['required', 'array', 'min:1'],
            'items.*.siswa_id' => ['required', 'exists:siswa,id'],
            'items.*.status_kehadiran' => ['required', 'in:hadir,sakit,izin,alpa'],
            'items.*.keterangan' => ['nullable', 'string'],
        ]);

        $jadwal = Jadwal::findOrFail($data['jadwal_id']);
        $hasil = $this->service->catatBanyak($jadwal, $data['tanggal'], $data['items']);

        return response()->json($hasil->load(['siswa']), 201);
    }

    public function show(Absensi $absensi): JsonResponse
    {
        return response()->json($absensi->load(['jadwal.kelas', 'siswa', 'guru']));
    }

    public function update(Request $request, Absensi $absensi): JsonResponse
    {
        $absensi->update($this->validated($request));

        return response()->json($absensi->load(['siswa', 'jadwal']));
    }

    public function destroy(Absensi $absensi): JsonResponse
    {
        $absensi->delete();

        return response()->json(['message' => 'Absensi dihapus.']);
    }

    private function validated(Request $request): array
    {
        return $request->validate([
            'jadwal_id' => ['required', 'exists:jadwal,id'],
            'siswa_id' => ['required', 'exists:siswa,id'],
            'guru_id' => ['required', 'exists:guru,id'],
            'tanggal' => ['required', 'date'],
            'status_kehadiran' => ['required', 'in:hadir,sakit,izin,alpa'],
            'keterangan' => ['nullable', 'string', 'max:255'],
        ]);
    }
}
