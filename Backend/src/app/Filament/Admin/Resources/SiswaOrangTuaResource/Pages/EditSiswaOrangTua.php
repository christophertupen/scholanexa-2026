<?php

namespace App\Filament\Admin\Resources\SiswaOrangTuaResource\Pages;

use App\Filament\Admin\Resources\SiswaOrangTuaResource;
use Filament\Actions;
use Filament\Resources\Pages\EditRecord;

class EditSiswaOrangTua extends EditRecord
{
    protected static string $resource = SiswaOrangTuaResource::class;

    protected function getHeaderActions(): array
    {
        return [
            Actions\DeleteAction::make(),
        ];
    }
}
