<?php

namespace App\Filament\Admin\Resources;

use App\Filament\Admin\Resources\TugasResource\Pages;
use App\Models\Tugas;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;

class TugasResource extends Resource
{
    protected static ?string $model = Tugas::class;

    protected static ?string $navigationIcon = 'heroicon-o-clipboard-document-list';

    protected static ?string $navigationGroup = 'Akademik';

    protected static ?int $navigationSort = 22;

    protected static ?string $recordTitleAttribute = 'judul';

    public static function form(Form $form): Form
    {
        return $form
            ->schema([
                Forms\Components\Select::make('guru_id')->required()->relationship('guru', 'nama')->searchable()->preload(),
                Forms\Components\Select::make('mata_pelajaran_id')->required()->relationship('mata_pelajaran', 'nama_mapel')->searchable()->preload(),
                Forms\Components\Select::make('kelas_id')->required()->relationship('kelas', 'nama_kelas')->searchable()->preload(),
                Forms\Components\TextInput::make('judul')->required()->maxLength(255),
                Forms\Components\Textarea::make('deskripsi')->columnSpanFull(),
                Forms\Components\TextInput::make('file_path')->maxLength(255),
                Forms\Components\TextInput::make('file_name')->maxLength(255),
                Forms\Components\DateTimePicker::make('deadline')->required(),
            ])
            ->columns(2);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('judul')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('kelas.nama_kelas')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('mata_pelajaran.nama_mapel')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('guru.nama')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('deadline')->dateTime()->sortable(),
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
            'index' => Pages\ListTugas::route('/'),
            'create' => Pages\CreateTugas::route('/create'),
            'edit' => Pages\EditTugas::route('/{record}/edit'),
        ];
    }
}
