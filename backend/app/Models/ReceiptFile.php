<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class ReceiptFile extends Model
{
    protected $primaryKey = 'file_id';

    public $timestamps = false;

    protected $guarded = [];
}
