<?php

namespace App\Filament\Admin\Resources;

use App\Filament\Admin\Resources\EmailOtpResource\Pages;
use App\Models\EmailOtp;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Model;

class EmailOtpResource extends Resource
{
    protected static ?string $model = EmailOtp::class;

    public static function canCreate(): bool
    {
        return false;
    }

    public static function canEdit(Model $record): bool
    {
        return false;
    }

    public static function canDelete(Model $record): bool
    {
        return false;
    }

    protected static ?string $navigationIcon = 'heroicon-o-key';

    protected static ?string $navigationGroup = 'Sistem';

    protected static ?int $navigationSort = 50;

    protected static ?string $recordTitleAttribute = 'id';

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('user.email')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('purpose')->badge()->sortable(),
                Tables\Columns\TextColumn::make('email_target')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('last_sent_at')->dateTime()->sortable(),
                Tables\Columns\TextColumn::make('attempts')->sortable(),
                Tables\Columns\TextColumn::make('expires_at')->dateTime()->sortable(),
                Tables\Columns\TextColumn::make('consumed_at')->dateTime()->sortable(),
                Tables\Columns\TextColumn::make('status')
                    ->label('Status')
                    ->getStateUsing(function (EmailOtp $record): string {
                        if ($record->consumed_at !== null) {
                            return 'Terpakai';
                        }

                        if ($record->expires_at?->isPast()) {
                            return 'Kedaluwarsa';
                        }

                        return 'Menunggu';
                    })
                    ->badge()
                    ->color(fn (string $state): string => match ($state) {
                        'Terpakai' => 'success',
                        'Kedaluwarsa' => 'danger',
                        default => 'warning',
                    }),
            ])
            ->filters([
                //
            ])
            ->actions([])
            ->bulkActions([]);
    }

    public static function getPages(): array
    {
        return [
            'index' => Pages\ListEmailOtp::route('/'),
        ];
    }
}
