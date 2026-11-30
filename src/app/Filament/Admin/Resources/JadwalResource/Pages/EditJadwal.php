<?php

namespace App\Filament\Admin\Resources\JadwalResource\Pages;

use App\Filament\Admin\Resources\JadwalResource;
use App\Services\JadwalService;
use Filament\Actions;
use Filament\Notifications\Notification;
use Filament\Resources\Pages\EditRecord;

class EditJadwal extends EditRecord
{
    protected static string $resource = JadwalResource::class;

    protected function getHeaderActions(): array
    {
        return [
            Actions\DeleteAction::make(),
        ];
    }

    protected function beforeSave(): void
    {
        $error = app(JadwalService::class)->cekBentrok($this->data, $this->getRecord()->id);

        if ($error !== null) {
            Notification::make()
                ->title($error)
                ->danger()
                ->send();

            $this->halt();
        }
    }
}
