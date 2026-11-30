<?php

namespace App\Filament\Admin\Resources;

use App\Filament\Admin\Resources\NilaiSemesterResource\Pages;
use App\Models\NilaiSemester;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;

class NilaiSemesterResource extends Resource
{
    protected static ?string $model = NilaiSemester::class;

    protected static ?string $navigationIcon = 'heroicon-o-chart-bar';

    protected static ?string $navigationGroup = 'Akademik';

    protected static ?int $navigationSort = 24;

    protected static ?string $recordTitleAttribute = 'id';

    public static function form(Form $form): Form
    {
        return $form
            ->schema([
                Forms\Components\Select::make('siswa_id')->required()->relationship('siswa', 'nama')->searchable()->preload(),
                Forms\Components\Select::make('mata_pelajaran_id')->required()->relationship('mata_pelajaran', 'nama_mapel')->searchable()->preload(),
                Forms\Components\Select::make('guru_id')->required()->relationship('guru', 'nama')->searchable()->preload(),
                Forms\Components\Select::make('kelas_id')->required()->relationship('kelas', 'nama_kelas')->searchable()->preload(),
                Forms\Components\Select::make('tahun_ajaran_id')->required()->relationship('tahun_ajaran', 'tahun_ajaran')->searchable()->preload(),
                Forms\Components\Select::make('semester')->required()->options(['ganjil' => 'ganjil', 'genap' => 'genap'])->native(false),
                Forms\Components\TextInput::make('nilai')->required()->numeric(),
                Forms\Components\Textarea::make('catatan_guru')->columnSpanFull(),
                Forms\Components\Select::make('status_lulus')->options(['lulus' => 'lulus', 'tidak_lulus' => 'tidak_lulus'])->native(false),
            ])
            ->columns(2);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('siswa.nama')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('mata_pelajaran.nama_mapel')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('kelas.nama_kelas')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('tahun_ajaran.tahun_ajaran')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('semester')->badge()->sortable(),
                Tables\Columns\TextColumn::make('nilai')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('status_lulus')->badge()->sortable(),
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
            'index' => Pages\ListNilaiSemester::route('/'),
            'create' => Pages\CreateNilaiSemester::route('/create'),
            'edit' => Pages\EditNilaiSemester::route('/{record}/edit'),
        ];
    }
}
