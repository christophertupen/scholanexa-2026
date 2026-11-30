<?php

namespace App\Filament\Admin\Resources\BiayaSekolahResource\Pages;

use App\Filament\Admin\Resources\BiayaSekolahResource;
use Filament\Actions;
use Filament\Resources\Pages\EditRecord;

class EditBiayaSekolah extends EditRecord
{
    protected static string $resource = BiayaSekolahResource::class;

    protected function getHeaderActions(): array
    {
        return [
            Actions\DeleteAction::make(),
        ];
    }
}
