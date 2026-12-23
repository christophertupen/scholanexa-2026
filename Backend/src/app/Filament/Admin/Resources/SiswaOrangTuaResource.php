<?php

namespace App\Filament\Admin\Resources;

use App\Filament\Admin\Resources\SiswaOrangTuaResource\Pages;
use App\Models\SiswaOrangTua;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;

class SiswaOrangTuaResource extends Resource
{
    protected static ?string $model = SiswaOrangTua::class;

    protected static ?string $navigationIcon = 'heroicon-o-link';

    protected static ?string $navigationGroup = 'Data Master';

    protected static ?int $navigationSort = 16;

    protected static ?string $recordTitleAttribute = 'id';

    public static function form(Form $form): Form
    {
        return $form
            ->schema([
                Forms\Components\Select::make('siswa_id')->required()->relationship('siswa', 'nama')->searchable()->preload(),
                Forms\Components\Select::make('orang_tua_id')->required()->relationship('orang_tua', 'nama')->searchable()->preload(),
                Forms\Components\Select::make('status')->required()->options(['pending' => 'pending', 'active' => 'active'])->native(false),
                Forms\Components\DateTimePicker::make('verified_at'),
                Forms\Components\Select::make('verified_by')->relationship('verifiedBy', 'name')->searchable()->preload(),
                Forms\Components\Select::make('linked_via')->required()->options(['nis' => 'nis', 'manual' => 'manual', 'google' => 'google'])->native(false),
            ])
            ->columns(2);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('siswa.nama')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('orang_tua.nama')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('status')->badge()->sortable(),
                Tables\Columns\TextColumn::make('verified_at')->dateTime()->sortable(),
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
            'index' => Pages\ListSiswaOrangTua::route('/'),
            'create' => Pages\CreateSiswaOrangTua::route('/create'),
            'edit' => Pages\EditSiswaOrangTua::route('/{record}/edit'),
        ];
    }
}
