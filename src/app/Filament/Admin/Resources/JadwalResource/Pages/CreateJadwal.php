<?php

namespace App\Filament\Admin\Resources\JadwalResource\Pages;

use App\Filament\Admin\Resources\JadwalResource;
use App\Services\JadwalService;
use Filament\Notifications\Notification;
use Filament\Resources\Pages\CreateRecord;

class CreateJadwal extends CreateRecord
{
    protected static string $resource = JadwalResource::class;

    protected function beforeCreate(): void
    {
        $error = app(JadwalService::class)->cekBentrok($this->data);

        if ($error !== null) {
            Notification::make()
                ->title($error)
                ->danger()
                ->send();

            $this->halt();
        }
    }
}
