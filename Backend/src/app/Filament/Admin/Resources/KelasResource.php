<?php

namespace App\Filament\Admin\Resources;

use App\Filament\Admin\Resources\KelasResource\Pages;
use App\Models\Kelas;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Forms\Get;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;
use Illuminate\Validation\Rules\Unique;

class KelasResource extends Resource
{
    protected static ?string $model = Kelas::class;

    protected static ?string $navigationIcon = 'heroicon-o-building-library';

    protected static ?string $navigationGroup = 'Data Master';

    protected static ?int $navigationSort = 12;

    protected static ?string $recordTitleAttribute = 'nama_kelas';

    public static function form(Form $form): Form
    {
        return $form
            ->schema([
                Forms\Components\Select::make('tahun_ajaran_id')->required()->relationship('tahun_ajaran', 'tahun_ajaran')->searchable()->preload(),
                Forms\Components\Select::make('tingkat')
                    ->required()
                    ->options([
                        10 => '10',
                        11 => '11',
                        12 => '12',
                    ])
                    ->native(false),
                Forms\Components\TextInput::make('nama_kelas')
                    ->required()
                    ->maxLength(50)
                    ->unique(
                        table: 'kelas',
                        column: 'nama_kelas',
                        ignoreRecord: true,
                        modifyRuleUsing: fn (Unique $rule, Get $get) => $rule->where(
                            'tahun_ajaran_id',
                            $get('tahun_ajaran_id'),
                        ),
                    )
                    ->validationMessages([
                        'unique' => 'Nama kelas ini sudah terdaftar pada tahun ajaran yang dipilih.',
                    ]),
            ])
            ->columns(2);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('tahun_ajaran.tahun_ajaran')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('tingkat')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('nama_kelas')->searchable()->sortable(),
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
            'index' => Pages\ListKelas::route('/'),
            'create' => Pages\CreateKelas::route('/create'),
            'edit' => Pages\EditKelas::route('/{record}/edit'),
        ];
    }
}
