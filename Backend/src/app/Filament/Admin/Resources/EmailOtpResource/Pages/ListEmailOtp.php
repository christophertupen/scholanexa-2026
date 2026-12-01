<?php

namespace App\Filament\Admin\Resources\EmailOtpResource\Pages;

use App\Filament\Admin\Resources\EmailOtpResource;
use Filament\Actions;
use Filament\Resources\Pages\ListRecords;

class ListEmailOtp extends ListRecords
{
    protected static string $resource = EmailOtpResource::class;

    protected function getHeaderActions(): array
    {
        return [
            Actions\CreateAction::make(),
        ];
    }
}
