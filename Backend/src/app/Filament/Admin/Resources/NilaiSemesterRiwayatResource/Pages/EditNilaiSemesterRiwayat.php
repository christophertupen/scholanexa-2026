<?php

namespace App\Filament\Admin\Resources\NilaiSemesterRiwayatResource\Pages;

use App\Filament\Admin\Resources\NilaiSemesterRiwayatResource;
use Filament\Actions;
use Filament\Resources\Pages\EditRecord;

class EditNilaiSemesterRiwayat extends EditRecord
{
    protected static string $resource = NilaiSemesterRiwayatResource::class;

    protected function getHeaderActions(): array
    {
        return [
            Actions\DeleteAction::make(),
        ];
    }
}
