<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Old MySQL database already has these tables: do nothing.
        if (Schema::hasTable('receipts')) {
            return;
        }

        Schema::create('categories', function (Blueprint $t) {
            $t->id('category_id');
            $t->string('category_name', 80)->unique();
            $t->timestamps();
        });

        foreach (['Shopping', 'Food & Drink', 'Utilities', 'Others'] as $name) {
            DB::table('categories')->insert([
                'category_name' => $name,
                'created_at' => now(),
                'updated_at' => now(),
            ]);
        }

        Schema::create('receipts', function (Blueprint $t) {
            $t->id('receipt_id');
            $t->unsignedBigInteger('user_id')->default(1)->index();
            $t->unsignedBigInteger('category_id')->nullable();
            $t->string('merchant_name', 200)->nullable();
            $t->string('merchant_address', 300)->nullable();
            $t->string('merchant_phone', 50)->nullable();
            $t->string('receipt_number', 100)->nullable();
            $t->date('receipt_date')->nullable();
            $t->string('currency_code', 3)->default('USD');
            $t->decimal('subtotal', 12, 2)->default(0);
            $t->decimal('tax_amount', 12, 2)->default(0);
            $t->decimal('discount_amount', 12, 2)->default(0);
            $t->decimal('tip_amount', 12, 2)->default(0);
            $t->decimal('total_amount', 12, 2)->default(0);
            $t->string('payment_method', 50)->nullable();
            $t->text('notes')->nullable();
            $t->string('processing_status', 30)->default('completed');
            $t->json('extracted_json')->nullable();
            $t->boolean('is_saved')->default(true);
            $t->timestamps();
        });

        Schema::create('receipt_items', function (Blueprint $t) {
            $t->id('receipt_item_id');
            $t->unsignedBigInteger('receipt_id')->index();
            $t->string('item_name', 200);
            $t->decimal('quantity', 10, 3)->default(1);
            $t->decimal('unit_price', 12, 2)->default(0);
            $t->decimal('line_total', 12, 2)->default(0);
            $t->timestamps();

            $t->foreign('receipt_id')->references('receipt_id')->on('receipts')->cascadeOnDelete();
        });

        Schema::create('receipt_files', function (Blueprint $t) {
            $t->id('file_id');
            $t->unsignedBigInteger('receipt_id')->index();
            $t->string('file_type', 20)->default('image');
            $t->string('original_file_name', 255)->nullable();
            $t->string('storage_path', 500);
            $t->string('mime_type', 100)->nullable();
            $t->unsignedBigInteger('file_size_bytes')->default(0);
            $t->boolean('is_primary')->default(true);
            $t->timestamps();

            $t->foreign('receipt_id')->references('receipt_id')->on('receipts')->cascadeOnDelete();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('receipt_files');
        Schema::dropIfExists('receipt_items');
        Schema::dropIfExists('receipts');
        Schema::dropIfExists('categories');
    }
};
