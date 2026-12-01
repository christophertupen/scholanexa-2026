<?php

namespace App\Filament\Admin\Resources;

use App\Filament\Admin\Resources\NilaiSemesterRiwayatResource\Pages;
use App\Models\NilaiSemesterRiwayat;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Model;

class NilaiSemesterRiwayatResource extends Resource
{
    protected static ?string $model = NilaiSemesterRiwayat::class;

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

    protected static ?string $navigationIcon = 'heroicon-o-clock';

    protected static ?string $navigationGroup = 'Akademik';

    protected static ?int $navigationSort = 25;

    protected static ?string $recordTitleAttribute = 'id';

    public static function form(Form $form): Form
    {
        return $form
            ->schema([
                Forms\Components\Select::make('nilai_semester_id')->required()->relationship('nilai_semester', 'id')->searchable()->preload(),
                Forms\Components\Select::make('diubah_oleh')->required()->relationship('diubahOleh', 'name')->searchable()->preload(),
                Forms\Components\Select::make('aksi')->required()->options(['dibuat' => 'dibuat', 'diubah' => 'diubah'])->native(false),
                Forms\Components\KeyValue::make('perubahan')->columnSpanFull(),
            ])
            ->columns(2);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('nilai_semester_id')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('diubahOleh.name')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('aksi')->badge()->sortable(),
                Tables\Columns\TextColumn::make('created_at')->dateTime()->sortable(),
            ])
            ->filters([
                //
            ])
            ->actions([
                Tables\Actions\EditAction::make(),
                Tables\Actions\DeleteAction::make(),
            ])
            ->bulkActions([
                Tables\Actions\BulkActionGroup::make([
                    Tables\Actions\DeleteBulkAction::make(),
                ]),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => Pages\ListNilaiSemesterRiwayat::route('/'),
            'create' => Pages\CreateNilaiSemesterRiwayat::route('/create'),
            'edit' => Pages\EditNilaiSemesterRiwayat::route('/{record}/edit'),
        ];
    }
}
