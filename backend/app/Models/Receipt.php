<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Receipt extends Model
{
    // Old MySQL table has created_at but may not have updated_at
    const UPDATED_AT = null;

    protected $primaryKey = 'receipt_id';

    protected $guarded = [];

    protected $casts = [
        'receipt_date' => 'date',
        'subtotal' => 'float',
        'tax_amount' => 'float',
        'discount_amount' => 'float',
        'tip_amount' => 'float',
        'total_amount' => 'float',
        'is_saved' => 'boolean',
    ];

    public function items(): HasMany
    {
        return $this->hasMany(ReceiptItem::class, 'receipt_id', 'receipt_id');
    }

    public function files(): HasMany
    {
        return $this->hasMany(ReceiptFile::class, 'receipt_id', 'receipt_id');
    }
}
