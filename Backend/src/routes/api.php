<?php

use App\Http\Controllers\Api\AbsensiController;
use App\Http\Controllers\Api\BankSoalController;
use App\Http\Controllers\Api\MateriController;
use App\Http\Controllers\Api\NilaiSemesterController;
use App\Http\Controllers\Api\PembayaranController;
use App\Http\Controllers\Api\PengaturanWebsiteController;
use App\Http\Controllers\Api\PengumpulanTugasController;
use App\Http\Controllers\Api\TagihanController;
use App\Http\Controllers\Api\TugasController;
use Illuminate\Support\Facades\Route;

Route::middleware(['web', 'auth', 'role:admin|akademik|guru'])->group(function (): void {
    Route::apiResource('materi', MateriController::class);
    Route::apiResource('tugas', TugasController::class)
        ->parameters(['tugas' => 'tugas']);

    Route::apiResource('pengumpulan-tugas', PengumpulanTugasController::class)
        ->parameters(['pengumpulan-tugas' => 'pengumpulanTugas']);

    Route::apiResource('bank-soal', BankSoalController::class)
        ->parameters(['bank-soal' => 'bankSoal']);

    Route::apiResource('nilai-semester', NilaiSemesterController::class)
        ->parameters(['nilai-semester' => 'nilaiSemester']);

    Route::post('absensi/bulk', [AbsensiController::class, 'bulk']);
    Route::apiResource('absensi', AbsensiController::class);
});

Route::middleware(['web', 'auth', 'role:admin|akademik'])->group(function (): void {
    Route::apiResource('tagihan', TagihanController::class);
    Route::post('pembayaran', [PembayaranController::class, 'store']);

    Route::get('pengaturan-website', [PengaturanWebsiteController::class, 'show']);
    Route::put('pengaturan-website', [PengaturanWebsiteController::class, 'update']);
});
