<?php

namespace App\Filament\Admin\Resources\TagihanResource\Pages;

use App\Filament\Admin\Resources\TagihanResource;
use Filament\Actions;
use Filament\Resources\Pages\ListRecords;

class ListTagihan extends ListRecords
{
    protected static string $resource = TagihanResource::class;

    protected function getHeaderActions(): array
    {
        return [
            Actions\CreateAction::make(),
        ];
    }
}
