<?php

namespace App\Filament\Admin\Resources\GuruResource\Pages;

use App\Filament\Admin\Resources\GuruResource;
use Filament\Actions;
use Filament\Resources\Pages\EditRecord;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\DB;

class EditGuru extends EditRecord
{
    protected static string $resource = GuruResource::class;

    protected function getHeaderActions(): array
    {
        return [
            Actions\DeleteAction::make(),
        ];
    }

    protected function mutateFormDataBeforeFill(array $data): array
    {
        $data['mata_pelajaran_ids'] = $this->getRecord()
            ->mataPelajaran()
            ->pluck('mata_pelajaran.id')
            ->all();

        return $data;
    }

    protected function handleRecordUpdate(Model $record, array $data): Model
    {
        $mapelIds = array_values(array_unique(array_filter($data['mata_pelajaran_ids'] ?? [])));
        unset($data['mata_pelajaran_ids']);

        return DB::transaction(function () use ($record, $data, $mapelIds): Model {
            $record->update($data);
            $record->mataPelajaran()->sync($mapelIds);

            return $record->refresh();
        });
    }
}
