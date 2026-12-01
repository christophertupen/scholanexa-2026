<?php

namespace App\Filament\Admin\Resources\NilaiSemesterResource\Pages;

use App\Filament\Admin\Resources\NilaiSemesterResource;
use Filament\Actions;
use Filament\Resources\Pages\ListRecords;

class ListNilaiSemester extends ListRecords
{
    protected static string $resource = NilaiSemesterResource::class;

    protected function getHeaderActions(): array
    {
        return [
            Actions\CreateAction::make(),
        ];
    }
}
