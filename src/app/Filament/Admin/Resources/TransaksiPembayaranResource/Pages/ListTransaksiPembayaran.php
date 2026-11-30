<?php

namespace App\Filament\Admin\Resources\TransaksiPembayaranResource\Pages;

use App\Filament\Admin\Resources\TransaksiPembayaranResource;
use Filament\Actions;
use Filament\Resources\Pages\ListRecords;

class ListTransaksiPembayaran extends ListRecords
{
    protected static string $resource = TransaksiPembayaranResource::class;

    protected function getHeaderActions(): array
    {
        return [
            Actions\CreateAction::make(),
        ];
    }
}
