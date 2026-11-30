<?php

namespace App\Filament\Admin\Resources\TransaksiPembayaranResource\Pages;

use App\Filament\Admin\Resources\TransaksiPembayaranResource;
use Filament\Actions;
use Filament\Resources\Pages\EditRecord;

class EditTransaksiPembayaran extends EditRecord
{
    protected static string $resource = TransaksiPembayaranResource::class;

    protected function getHeaderActions(): array
    {
        return [
            Actions\DeleteAction::make(),
        ];
    }
}
