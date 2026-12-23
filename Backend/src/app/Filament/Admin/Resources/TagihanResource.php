<?php

namespace App\Filament\Admin\Resources;

use App\Filament\Admin\Resources\TagihanResource\Pages;
use App\Models\Tagihan;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;

class TagihanResource extends Resource
{
    protected static ?string $model = Tagihan::class;

    protected static ?string $navigationIcon = 'heroicon-o-banknotes';

    protected static ?string $navigationGroup = 'Keuangan';

    protected static ?int $navigationSort = 30;

    protected static ?string $recordTitleAttribute = 'id';

    public static function form(Form $form): Form
    {
        return $form
            ->schema([
                Forms\Components\Select::make('siswa_id')->required()->relationship('siswa', 'nama')->searchable()->preload(),
                Forms\Components\Select::make('jenis')
                    ->required()
                    ->options(['spp' => 'spp', 'buku' => 'buku', 'seragam' => 'seragam'])
                    ->default('spp')
                    ->native(false),
                Forms\Components\TextInput::make('periode')
                    ->maxLength(7)
                    ->regex('/^\d{4}-(0[1-9]|1[0-2])$/')
                    ->default(fn (): string => now()->format('Y-m'))
                    ->placeholder('YYYY-MM')
                    ->helperText('Format YYYY-MM, contoh 2026-11 (maksimal 7 karakter).')
                    ->validationMessages([
                        'regex' => 'Periode harus berformat YYYY-MM, contoh 2026-11.',
                    ]),
                Forms\Components\TextInput::make('nominal')->required()->numeric(),
                Forms\Components\DatePicker::make('jatuh_tempo')->required(),
                Forms\Components\Select::make('status')
                    ->required()
                    ->options(['belum' => 'Belum Dibayar', 'lunas' => 'Lunas'])
                    ->default('belum')
                    ->native(false),
                Forms\Components\DateTimePicker::make('paid_at'),
                Forms\Components\Select::make('dioverride_oleh')->relationship('dioverrideOleh', 'name')->searchable()->preload(),
                Forms\Components\DateTimePicker::make('override_at'),
                Forms\Components\Textarea::make('override_alasan')->columnSpanFull(),
            ])
            ->columns(2);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('siswa.nama')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('jenis')->badge()->sortable(),
                Tables\Columns\TextColumn::make('periode')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('nominal')->money('IDR')->sortable(),
                Tables\Columns\TextColumn::make('jatuh_tempo')->date()->sortable(),
                Tables\Columns\TextColumn::make('status')
                    ->badge()
                    ->formatStateUsing(fn (string $state): string => $state === 'lunas' ? 'Lunas' : 'Belum Dibayar')
                    ->color(fn (string $state): string => $state === 'lunas' ? 'success' : 'warning')
                    ->sortable(),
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
            'index' => Pages\ListTagihan::route('/'),
            'create' => Pages\CreateTagihan::route('/create'),
            'edit' => Pages\EditTagihan::route('/{record}/edit'),
        ];
    }
}
