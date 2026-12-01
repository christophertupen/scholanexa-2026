<?php

namespace App\Filament\Admin\Resources;

use App\Filament\Admin\Resources\AbsensiResource\Pages;
use App\Models\Absensi;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;

class AbsensiResource extends Resource
{
    protected static ?string $model = Absensi::class;

    protected static ?string $navigationIcon = 'heroicon-o-check-badge';

    protected static ?string $navigationGroup = 'Akademik';

    protected static ?int $navigationSort = 26;

    protected static ?string $recordTitleAttribute = 'id';

    public static function form(Form $form): Form
    {
        return $form
            ->schema([
                Forms\Components\Select::make('jadwal_id')->required()->relationship('jadwal', 'id')->searchable()->preload(),
                Forms\Components\Select::make('siswa_id')->required()->relationship('siswa', 'nama')->searchable()->preload(),
                Forms\Components\Select::make('guru_id')->required()->relationship('guru', 'nama')->searchable()->preload(),
                Forms\Components\DatePicker::make('tanggal')->required(),
                Forms\Components\Select::make('status_kehadiran')->required()->options(['hadir' => 'hadir', 'sakit' => 'sakit', 'izin' => 'izin', 'alpa' => 'alpa'])->native(false),
                Forms\Components\TextInput::make('keterangan')->maxLength(255),
            ])
            ->columns(2);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('tanggal')->date()->sortable(),
                Tables\Columns\TextColumn::make('siswa.nama')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('jadwal.kelas.nama_kelas')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('status_kehadiran')->badge()->sortable(),
                Tables\Columns\TextColumn::make('keterangan')->searchable()->sortable(),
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
            'index' => Pages\ListAbsensi::route('/'),
            'create' => Pages\CreateAbsensi::route('/create'),
            'edit' => Pages\EditAbsensi::route('/{record}/edit'),
        ];
    }
}
