<?php

namespace App\Filament\Admin\Resources;

use App\Filament\Admin\Resources\JadwalResource\Pages;
use App\Models\Guru;
use App\Models\MataPelajaran;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Forms\Get;
use Filament\Forms\Set;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;
use Illuminate\Support\Facades\Auth;

class JadwalResource extends Resource
{
    protected static ?string $model = \App\Models\Jadwal::class;

    protected static ?string $navigationIcon = 'heroicon-o-calendar-days';

    protected static ?string $navigationGroup = 'Akademik';

    protected static ?int $navigationSort = 20;

    protected static ?string $recordTitleAttribute = 'id';

    public static function isGuru(): bool
    {
        return Auth::user()?->role === 'guru';
    }

    public static function guruIdForCurrentUser(): ?int
    {
        if (! static::isGuru()) {
            return null;
        }

        $guruId = Guru::query()->where('user_id', Auth::id())->value('id');

        return $guruId !== null ? (int) $guruId : null;
    }

    public static function form(Form $form): Form
    {
        $mataPelajaran = Forms\Components\Select::make('mata_pelajaran_id')
            ->label('Mata Pelajaran')
            ->required()
            ->relationship('mata_pelajaran', 'nama_mapel')
            ->getOptionLabelFromRecordUsing(
                fn (MataPelajaran $record): string => "{$record->kode_mapel} - {$record->nama_mapel}"
            )
            ->searchable()
            ->preload()
            ->live()
            ->afterStateUpdated(function ($state, Set $set): void {
                $set(
                    'kode_mapel',
                    $state
                        ? (MataPelajaran::query()->whereKey($state)->value('kode_mapel') ?? '')
                        : '',
                );
            });

        // Admin/akademik boleh menambah mata pelajaran baru langsung dari form ini.
        if (! static::isGuru()) {
            $mataPelajaran->createOptionForm([
                Forms\Components\TextInput::make('kode_mapel')
                    ->label('Kode Mata Pelajaran')
                    ->required()
                    ->maxLength(255)
                    ->unique(table: 'mata_pelajaran', column: 'kode_mapel'),
                Forms\Components\TextInput::make('nama_mapel')
                    ->label('Nama Mata Pelajaran')
                    ->required()
                    ->maxLength(255),
                Forms\Components\Textarea::make('deskripsi'),
            ]);
        }

        return $form
            ->schema([
                $mataPelajaran,
                Forms\Components\TextInput::make('kode_mapel')
                    ->label('Kode Mata Pelajaran')
                    ->disabled()
                    ->dehydrated(false)
                    ->afterStateHydrated(function (Forms\Components\TextInput $component, Get $get): void {
                        $component->state(
                            $get('mata_pelajaran_id')
                                ? (MataPelajaran::query()->whereKey($get('mata_pelajaran_id'))->value('kode_mapel') ?? '')
                                : '',
                        );
                    }),
                Forms\Components\Select::make('kelas_id')
                    ->label('Kelas')
                    ->required()
                    ->relationship('kelas', 'nama_kelas')
                    ->searchable()
                    ->preload(),
                Forms\Components\Select::make('guru_id')
                    ->label('Guru')
                    ->required(fn (): bool => ! static::isGuru())
                    ->relationship('guru', 'nama')
                    ->searchable()
                    ->preload()
                    ->visible(fn (): bool => ! static::isGuru()),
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
                Tables\Columns\TextColumn::make('mata_pelajaran.kode_mapel')->label('Kode Mapel')->searchable()->sortable(),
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
