<?php

namespace App\Filament\Admin\Resources;

use App\Filament\Admin\Resources\PengaturanWebsiteResource\Pages;
use App\Models\PengaturanWebsite;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;

class PengaturanWebsiteResource extends Resource
{
    protected static ?string $model = PengaturanWebsite::class;

    protected static ?string $navigationIcon = 'heroicon-o-cog-6-tooth';

    protected static ?string $navigationGroup = 'Pengaturan';

    protected static ?int $navigationSort = 40;

    protected static ?string $recordTitleAttribute = 'nama_website';

    public static function form(Form $form): Form
    {
        return $form
            ->schema([
                Forms\Components\TextInput::make('nama_website')->required()->maxLength(255),
                Forms\Components\TextInput::make('logo')->maxLength(255),
                Forms\Components\TextInput::make('favicon')->maxLength(255),
                Forms\Components\TextInput::make('hero_title')->maxLength(255),
                Forms\Components\TextInput::make('hero_subtitle')->maxLength(255),
                Forms\Components\TextInput::make('hero_image')->maxLength(255),
                Forms\Components\TextInput::make('nomor_whatsapp')->maxLength(255),
                Forms\Components\TextInput::make('email')->maxLength(255),
                Forms\Components\Textarea::make('alamat')->columnSpanFull(),
                Forms\Components\TextInput::make('jam_operasional')->maxLength(255),
            ])
            ->columns(2);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('nama_website')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('email')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('nomor_whatsapp')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('jam_operasional')->searchable()->sortable(),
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
            'index' => Pages\ListPengaturanWebsite::route('/'),
            'create' => Pages\CreatePengaturanWebsite::route('/create'),
            'edit' => Pages\EditPengaturanWebsite::route('/{record}/edit'),
        ];
    }
}
