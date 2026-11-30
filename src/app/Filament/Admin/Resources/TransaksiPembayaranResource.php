<?php

namespace App\Filament\Admin\Resources;

use App\Filament\Admin\Resources\TransaksiPembayaranResource\Pages;
use App\Models\TransaksiPembayaran;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;

class TransaksiPembayaranResource extends Resource
{
    protected static ?string $model = TransaksiPembayaran::class;

    protected static ?string $navigationIcon = 'heroicon-o-credit-card';

    protected static ?string $navigationGroup = 'Keuangan';

    protected static ?int $navigationSort = 31;

    protected static ?string $recordTitleAttribute = 'order_id';

    public static function form(Form $form): Form
    {
        return $form
            ->schema([
                Forms\Components\Select::make('tagihan_id')->required()->relationship('tagihan', 'id')->searchable()->preload(),
                Forms\Components\Select::make('orang_tua_id')->required()->relationship('orang_tua', 'nama')->searchable()->preload(),
                Forms\Components\TextInput::make('order_id')->required()->maxLength(255),
                Forms\Components\TextInput::make('midtrans_transaction_id')->maxLength(255),
                Forms\Components\TextInput::make('snap_token')->maxLength(255),
                Forms\Components\TextInput::make('gross_amount')->required()->numeric(),
                Forms\Components\TextInput::make('payment_type')->maxLength(255),
                Forms\Components\TextInput::make('transaction_status')->maxLength(255),
                Forms\Components\TextInput::make('fraud_status')->maxLength(255),
                Forms\Components\KeyValue::make('midtrans_response')->columnSpanFull(),
                Forms\Components\DateTimePicker::make('expired_at'),
                Forms\Components\DateTimePicker::make('paid_at'),
            ])
            ->columns(2);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('order_id')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('tagihan.siswa.nama')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('orang_tua.nama')->searchable()->sortable(),
                Tables\Columns\TextColumn::make('gross_amount')->money('IDR')->sortable(),
                Tables\Columns\TextColumn::make('transaction_status')->badge()->sortable(),
                Tables\Columns\TextColumn::make('paid_at')->dateTime()->sortable(),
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
            'index' => Pages\ListTransaksiPembayaran::route('/'),
            'create' => Pages\CreateTransaksiPembayaran::route('/create'),
            'edit' => Pages\EditTransaksiPembayaran::route('/{record}/edit'),
        ];
    }
}
