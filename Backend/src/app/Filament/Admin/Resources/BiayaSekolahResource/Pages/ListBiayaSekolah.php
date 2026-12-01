<?php

namespace App\Filament\Admin\Resources\BiayaSekolahResource\Pages;

use App\Filament\Admin\Resources\BiayaSekolahResource;
use Filament\Actions;
use Filament\Resources\Pages\ListRecords;

class ListBiayaSekolah extends ListRecords
{
    protected static string $resource = BiayaSekolahResource::class;

    protected function getHeaderActions(): array
    {
        return [
            Actions\CreateAction::make(),
        ];
    }
}
