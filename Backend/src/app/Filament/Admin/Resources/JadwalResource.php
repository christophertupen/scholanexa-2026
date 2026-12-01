<?php

namespace App\Filament\Admin\Resources;

use App\Filament\Admin\Resources\JadwalResource\Pages;
use App\Models\Jadwal;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;

class JadwalResource extends Resource
{
    protected static ?string $model = Jadwal::class;

    protected static ?string $navigationIcon = 'heroicon-o-calendar-days';

    protected static ?string $navigationGroup = 'Akademik';

    protected static ?int $navigationSort = 20;

    protected static ?string $recordTitleAttribute = 'id';

    public static function form(Form $form): Form
    {
        return $form
            ->schema([
                Forms\Components\Select::make('kelas_id')->required()->relationship('kelas', 'nama_kelas')->searchable()->preload(),
                Forms\Components\Select::make('guru_id')->required()->relationship('guru', 'nama')->searchable()->preload(),
                Forms\Components\Select::make('mata_pelajaran_id')->required()->relationship('mata_pelajaran', 'nama_mapel')->searchable()->preload(),
                Forms\Components\Select::make('hari')->required()->options(['senin' => 'senin', 'selasa' => 'selasa', 'rabu' => 'rabu', 'kamis' => 'kamis', 'jumat' => 'jumat', 'sabtu' => 'sabtu'])->native(false),
                Forms\Components\TimePicker::make('jam_mulai')->required(),
                Forms\Components\TimePicker::make('jam_selesai')->required(),
                Forms\Components\TextInput::make('ruang')->maxLength(255),
            ])
            ->columns(2);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('kelas.nama_kelas')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('hari')->badge()->sortable(),
                Tables\Columns\TextColumn::make('jam_mulai')->time()->sortable(),
                Tables\Columns\TextColumn::make('jam_selesai')->time()->sortable(),
                Tables\Columns\TextColumn::make('mata_pelajaran.nama_mapel')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('guru.nama')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('ruang')->searchable()->sortable(),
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
            'index' => Pages\ListJadwal::route('/'),
            'create' => Pages\CreateJadwal::route('/create'),
            'edit' => Pages\EditJadwal::route('/{record}/edit'),
        ];
    }
}
