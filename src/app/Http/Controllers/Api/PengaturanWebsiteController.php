<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\PengaturanWebsite;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PengaturanWebsiteController extends Controller
{
    public function show(): JsonResponse
    {
        return response()->json(PengaturanWebsite::firstOrCreate(['id' => 1], [
            'nama_website' => 'ScholaNexa',
        ]));
    }

    public function update(Request $request): JsonResponse
    {
        $data = $request->validate([
            'nama_website' => ['required', 'string', 'max:255'],
            'logo' => ['nullable', 'string', 'max:500'],
            'favicon' => ['nullable', 'string', 'max:500'],
            'hero_title' => ['nullable', 'string', 'max:255'],
            'hero_subtitle' => ['nullable', 'string', 'max:255'],
            'hero_image' => ['nullable', 'string', 'max:500'],
            'nomor_whatsapp' => ['nullable', 'string', 'max:20'],
            'email' => ['nullable', 'email', 'max:255'],
            'alamat' => ['nullable', 'string'],
            'jam_operasional' => ['nullable', 'string', 'max:255'],
        ]);

        $pengaturan = PengaturanWebsite::firstOrCreate(['id' => 1]);
        $pengaturan->update($data);

        return response()->json($pengaturan->refresh());
    }
}
