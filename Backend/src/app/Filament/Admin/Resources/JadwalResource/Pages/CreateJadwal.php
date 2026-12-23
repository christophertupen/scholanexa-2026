<?php

namespace App\Filament\Admin\Resources\JadwalResource\Pages;

use App\Filament\Admin\Resources\JadwalResource;
use App\Services\JadwalService;
use Filament\Notifications\Notification;
use Filament\Resources\Pages\CreateRecord;

class CreateJadwal extends CreateRecord
{
    protected static string $resource = JadwalResource::class;

    protected function mutateFormDataBeforeCreate(array $data): array
    {
        if (JadwalResource::isGuru()) {
            $guruId = JadwalResource::guruIdForCurrentUser();

            if ($guruId === null) {
                Notification::make()
                    ->title('Profil guru tidak ditemukan untuk akun ini.')
                    ->danger()
                    ->send();

                $this->halt();
            }

            $data['guru_id'] = $guruId;
        }

        return $data;
    }

    protected function beforeCreate(): void
    {
        if (JadwalResource::isGuru()) {
            $this->data['guru_id'] = JadwalResource::guruIdForCurrentUser();
        }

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
