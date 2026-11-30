<?php

namespace App\Filament\Admin\Resources;

use App\Filament\Admin\Resources\BiayaSekolahResource\Pages;
use App\Models\BiayaSekolah;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;

class BiayaSekolahResource extends Resource
{
    protected static ?string $model = BiayaSekolah::class;

    protected static ?string $navigationIcon = 'heroicon-o-calculator';

    protected static ?string $navigationGroup = 'Keuangan';

    protected static ?int $navigationSort = 32;

    protected static ?string $recordTitleAttribute = 'id';

    public static function form(Form $form): Form
    {
        return $form
            ->schema([
                Forms\Components\Select::make('tahun_ajaran_id')->required()->relationship('tahun_ajaran', 'tahun_ajaran')->searchable()->preload(),
                Forms\Components\TextInput::make('tingkat')->required()->numeric(),
                Forms\Components\Select::make('jenis')->required()->options(['spp' => 'spp', 'buku' => 'buku', 'seragam' => 'seragam'])->native(false),
                Forms\Components\TextInput::make('nominal')->required()->numeric(),
                Forms\Components\TextInput::make('keterangan')->maxLength(255),
            ])
            ->columns(2);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('tahun_ajaran.tahun_ajaran')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('tingkat')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('jenis')->badge()->sortable(),
                Tables\Columns\TextColumn::make('nominal')->money('IDR')->sortable(),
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
            'index' => Pages\ListBiayaSekolah::route('/'),
            'create' => Pages\CreateBiayaSekolah::route('/create'),
            'edit' => Pages\EditBiayaSekolah::route('/{record}/edit'),
        ];
    }
}
