<?php

namespace App\Filament\Admin\Resources;

use App\Filament\Admin\Resources\PengumpulanTugasResource\Pages;
use App\Models\PengumpulanTugas;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;

class PengumpulanTugasResource extends Resource
{
    protected static ?string $model = PengumpulanTugas::class;

    protected static ?string $navigationIcon = 'heroicon-o-arrow-up-tray';

    protected static ?string $navigationGroup = 'Akademik';

    protected static ?int $navigationSort = 23;

    protected static ?string $recordTitleAttribute = 'id';

    public static function form(Form $form): Form
    {
        return $form
            ->schema([
                Forms\Components\Select::make('tugas_id')->required()->relationship('tugas', 'judul')->searchable()->preload(),
                Forms\Components\Select::make('siswa_id')->required()->relationship('siswa', 'nama')->searchable()->preload(),
                Forms\Components\TextInput::make('file_jawaban')->required()->maxLength(255),
                Forms\Components\TextInput::make('file_name')->maxLength(255),
                Forms\Components\DateTimePicker::make('waktu_kumpul')->required(),
                Forms\Components\Select::make('status')->required()->options(['dikumpulkan' => 'dikumpulkan', 'terlambat' => 'terlambat', 'dinilai' => 'dinilai'])->native(false),
                Forms\Components\TextInput::make('nilai')->numeric(),
                Forms\Components\Textarea::make('catatan_guru')->columnSpanFull(),
                Forms\Components\Select::make('dinilai_oleh')->relationship('dinilaiOleh', 'name')->searchable()->preload(),
                Forms\Components\DateTimePicker::make('dinilai_at'),
            ])
            ->columns(2);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('tugas.judul')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('siswa.nama')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('status')->badge()->sortable(),
                Tables\Columns\TextColumn::make('nilai')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('waktu_kumpul')->dateTime()->sortable(),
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
            'index' => Pages\ListPengumpulanTugas::route('/'),
            'create' => Pages\CreatePengumpulanTugas::route('/create'),
            'edit' => Pages\EditPengumpulanTugas::route('/{record}/edit'),
        ];
    }
}
