<?php

namespace App\Filament\Admin\Resources\SiswaOrangTuaResource\Pages;

use App\Filament\Admin\Resources\SiswaOrangTuaResource;
use Filament\Actions;
use Filament\Resources\Pages\ListRecords;

class ListSiswaOrangTua extends ListRecords
{
    protected static string $resource = SiswaOrangTuaResource::class;

    protected function getHeaderActions(): array
    {
        return [
            Actions\CreateAction::make(),
        ];
    }
}
