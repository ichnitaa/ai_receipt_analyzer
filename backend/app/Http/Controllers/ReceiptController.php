<?php

namespace App\Http\Controllers;

use App\Models\Receipt;
use App\Services\ReceiptAnalyzer;
use App\Support\ReceiptHelpers as H;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Process;
use InvalidArgumentException;
use Throwable;

class ReceiptController extends Controller
{
    private function fail(string $message, int $status = 400): JsonResponse
    {
        return response()->json(['success' => false, 'message' => $message], $status);
    }

    // GET /api/health.php
    public function health(): JsonResponse
    {
        try {
            DB::select('select 1');
            $bin = (string) env('TESSERACT_BIN', 'tesseract');
            $tesseract = 'not found: install Tesseract or set TESSERACT_BIN in .env';
            try {
                $r = Process::run([$bin, '--version']);
                if ($r->successful()) {
                    $tesseract = trim(strtok($r->output() ?: $r->errorOutput(), "\n") ?: 'available');
                }
            } catch (Throwable $e) {
            }
            return response()->json([
                'success' => true,
                'message' => 'Laravel API is running and the database is connected.',
                'database' => 'connected',
                'tesseract' => $tesseract,
                'ai_extraction' => preg_match('/^sk-ant-/', (string) env('ANTHROPIC_API_KEY', ''))
                    ? 'enabled' : 'disabled (basic OCR text parser will be used)',
            ]);
        } catch (Throwable $e) {
            return $this->fail('Health check failed. Check PHP, database and Tesseract configuration.', 500);
        }
    }

    // GET /api/list_receipts.php
    public function index(): JsonResponse
    {
        try {
            $receipts = Receipt::query()
                ->select('receipt_id', 'merchant_name', 'receipt_date', 'currency_code', 'subtotal',
                    'tax_amount', 'total_amount', 'notes', 'created_at')
                ->with(['items' => fn ($q) => $q
                    ->select('receipt_item_id', 'receipt_id', 'item_name', 'quantity', 'unit_price', 'line_total')
                    ->orderBy('receipt_item_id')])
                ->where('user_id', H::userId())
                ->where('is_saved', true)
                ->orderByDesc('created_at')
                ->orderByDesc('receipt_id')
                ->limit(200)
                ->get()
                ->map(fn ($r) => [
                    'receipt_id' => $r->receipt_id,
                    'merchant_name' => $r->merchant_name,
                    'receipt_date' => $r->receipt_date?->format('Y-m-d'),
                    'currency_code' => $r->currency_code,
                    'subtotal' => $r->subtotal,
                    'tax_amount' => $r->tax_amount,
                    'total_amount' => $r->total_amount,
                    'notes' => $r->notes,
                    'created_at' => $r->created_at?->format('Y-m-d H:i:s'),
                    'items' => $r->items->map(fn ($i) => [
                        'item_name' => $i->item_name,
                        'quantity' => $i->quantity,
                        'unit_price' => $i->unit_price,
                        'line_total' => $i->line_total,
                    ])->values(),
                ])->values();

            return response()->json(['success' => true, 'receipts' => $receipts]);
        } catch (Throwable $e) {
            return $this->fail('Database error: ' . $e->getMessage(), 500);
        }
    }

    // POST /api/get_receipt.php   {"receipt_id": 1}
    public function show(Request $request): JsonResponse
    {
        $id = (int) $request->input('receipt_id', 0);
        if ($id <= 0) {
            return $this->fail('receipt_id is required.', 400);
        }
        try {
            $r = Receipt::with(['items' => fn ($q) => $q->orderBy('receipt_item_id')])
                ->where('receipt_id', $id)
                ->where('user_id', H::userId())
                ->first();
            if (!$r) {
                return $this->fail('Receipt not found.', 404);
            }
            return response()->json([
                'success' => true,
                'receipt' => [
                    'receipt_id' => $r->receipt_id,
                    'merchant_name' => $r->merchant_name,
                    'merchant_address' => $r->merchant_address,
                    'receipt_number' => $r->receipt_number,
                    'receipt_date' => $r->receipt_date?->format('Y-m-d'),
                    'currency_code' => $r->currency_code,
                    'subtotal' => $r->subtotal,
                    'tax_amount' => $r->tax_amount,
                    'total_amount' => $r->total_amount,
                    'notes' => $r->notes,
                    'items' => $r->items->map(fn ($i) => [
                        'item_name' => $i->item_name,
                        'quantity' => $i->quantity,
                        'unit_price' => $i->unit_price,
                        'line_total' => $i->line_total,
                    ])->values(),
                ],
            ]);
        } catch (Throwable $e) {
            return $this->fail('Database error: ' . $e->getMessage(), 500);
        }
    }

    // POST /api/save_receipt.php
    public function store(Request $request): JsonResponse
    {
        $in = $request->json()->all() ?: $request->all();
        if (!is_array($in) || !$in) {
            return $this->fail('Invalid JSON body.', 400);
        }

        $merchantName = H::txt($in['merchant_name'] ?? null, 200);
        if ($merchantName === null) {
            return $this->fail('Merchant name is required.', 422);
        }

        $date = H::validDate($in['receipt_date'] ?? null);
        if ($date === null) {
            return $this->fail('Invalid receipt date. Use YYYY-MM-DD.', 422);
        }

        $currency = strtoupper(trim((string) ($in['currency_code'] ?? 'USD')));
        if (!preg_match('/^[A-Z]{3}$/', $currency)) {
            return $this->fail('Invalid currency code.', 422);
        }

        $fileToken = (string) ($in['file_token'] ?? '');
        if (!preg_match('/^[a-f0-9]{32}$/', $fileToken)) {
            return $this->fail('Invalid file token. Please scan again.', 400);
        }

        $uploadDir = ReceiptAnalyzer::uploadDir() . '/';
        if (!is_dir($uploadDir)) {
            return $this->fail('Upload directory does not exist.', 500);
        }
        $imagePath = null;
        foreach (glob($uploadDir . $fileToken . '.*') ?: [] as $match) {
            if (is_file($match)) {
                $imagePath = $match;
                break;
            }
        }
        if ($imagePath === null) {
            return $this->fail('Receipt image not found. Please scan again.', 404);
        }

        $mime = (string) (new \finfo(FILEINFO_MIME_TYPE))->file($imagePath);
        $fileSize = filesize($imagePath);
        if (!in_array($mime, ['image/jpeg', 'image/png', 'image/webp'], true)) {
            return $this->fail('Unsupported receipt image format.', 422);
        }
        if ($fileSize === false || $fileSize <= 0) {
            return $this->fail('Invalid receipt image.', 422);
        }

        $items = $in['items'] ?? [];
        if (!is_array($items) || count($items) === 0) {
            return $this->fail('At least one receipt item is required.', 422);
        }

        $savedItems = [];
        $calculatedSubtotal = 0.0;
        try {
            foreach ($items as $item) {
                if (!is_array($item)) {
                    throw new InvalidArgumentException('Invalid receipt item.');
                }
                $itemName = H::txt($item['item_name'] ?? null, 200);
                if ($itemName === null) {
                    throw new InvalidArgumentException('Item name is required.');
                }
                $quantity = $item['quantity'] ?? null;
                if (!is_numeric($quantity) || !is_finite((float) $quantity) || (float) $quantity <= 0) {
                    throw new InvalidArgumentException('Invalid item quantity.');
                }
                $quantity = (float) $quantity;
                $unitPrice = H::strictMoney($item['unit_price'] ?? null);
                $lineTotal = round($quantity * $unitPrice, 2);

                $savedItems[] = [
                    'item_name' => $itemName,
                    'quantity' => $quantity,
                    'unit_price' => $unitPrice,
                    'line_total' => $lineTotal,
                ];
                $calculatedSubtotal += $lineTotal;
            }
            $calculatedSubtotal = round($calculatedSubtotal, 2);

            $subtotal = H::strictMoney($in['subtotal'] ?? $calculatedSubtotal);
            if (abs($subtotal - $calculatedSubtotal) > 0.02) {
                return $this->fail('Subtotal does not match receipt items.', 422);
            }
            $taxAmount = H::strictMoney($in['tax_amount'] ?? 0);
            $discountAmount = H::strictMoney($in['discount_amount'] ?? 0);
            $tipAmount = H::strictMoney($in['tip_amount'] ?? 0);

            $expectedTotal = round(max(0, $calculatedSubtotal + $taxAmount - $discountAmount + $tipAmount), 2);
            $totalAmount = H::strictMoney($in['total_amount'] ?? $expectedTotal);
            if (abs($totalAmount - $expectedTotal) > 0.02) {
                return $this->fail('Total amount does not match receipt calculations.', 422);
            }
        } catch (InvalidArgumentException $e) {
            return $this->fail($e->getMessage(), 422);
        }

        $categoryName = H::txt($in['category'] ?? null, 80);
        $paymentMethod = H::txt($in['payment_method'] ?? null, 50);
        $notes = H::txt($in['notes'] ?? null, 1000);
        $merchantAddress = H::txt($in['merchant_address'] ?? null, 300);
        $merchantPhone = H::txt($in['merchant_phone'] ?? null, 50);
        $receiptNumber = H::txt($in['receipt_number'] ?? null, 100);
        $originalFileName = H::txt($in['original_file_name'] ?? null, 255) ?? 'receipt';

        $extracted = $in;
        unset($extracted['file_token']);
        $extracted['items'] = $savedItems;
        $extracted['subtotal'] = $subtotal;
        $extracted['tax_amount'] = $taxAmount;
        $extracted['discount_amount'] = $discountAmount;
        $extracted['tip_amount'] = $tipAmount;
        $extracted['total_amount'] = $totalAmount;

        try {
            $receiptId = DB::transaction(function () use (
                $categoryName, $merchantName, $merchantAddress, $merchantPhone, $receiptNumber,
                $date, $currency, $subtotal, $taxAmount, $discountAmount, $tipAmount, $totalAmount,
                $paymentMethod, $notes, $extracted, $savedItems, $originalFileName, $imagePath, $mime, $fileSize
            ) {
                $categoryId = null;
                if ($categoryName !== null) {
                    $found = DB::table('categories')->where('category_name', $categoryName)->value('category_id');
                    $categoryId = $found !== null ? (int) $found : null;
                }

                $receipt = Receipt::create([
                    'user_id' => H::userId(),
                    'category_id' => $categoryId,
                    'merchant_name' => $merchantName,
                    'merchant_address' => $merchantAddress,
                    'merchant_phone' => $merchantPhone,
                    'receipt_number' => $receiptNumber,
                    'receipt_date' => $date,
                    'currency_code' => $currency,
                    'subtotal' => $subtotal,
                    'tax_amount' => $taxAmount,
                    'discount_amount' => $discountAmount,
                    'tip_amount' => $tipAmount,
                    'total_amount' => $totalAmount,
                    'payment_method' => $paymentMethod,
                    'notes' => $notes,
                    'processing_status' => 'completed',
                    'extracted_json' => json_encode($extracted, JSON_UNESCAPED_UNICODE),
                    'is_saved' => true,
                ]);

                foreach ($savedItems as $item) {
                    $receipt->items()->create($item);
                }

                $receipt->files()->create([
                    'file_type' => 'image',
                    'original_file_name' => $originalFileName,
                    'storage_path' => 'storage/app/uploads/' . basename($imagePath),
                    'mime_type' => $mime,
                    'file_size_bytes' => $fileSize,
                    'is_primary' => true,
                ]);

                return $receipt->receipt_id;
            });

            return response()->json([
                'success' => true,
                'message' => 'Receipt saved successfully.',
                'receipt_id' => $receiptId,
            ], 201);
        } catch (Throwable $e) {
            return $this->fail('Error: ' . $e->getMessage() . ' in ' . basename($e->getFile()) . ' on line ' . $e->getLine(), 500);
        }
    }

    // POST /api/update_notes.php  or  /api/update_receipt.php   {"receipt_id":1,"notes":"..."}
    public function updateNotes(Request $request): JsonResponse
    {
        $id = (int) $request->input('receipt_id', 0);
        if ($id <= 0) {
            return $this->fail('receipt_id is required.', 400);
        }
        try {
            Receipt::where('receipt_id', $id)
                ->where('user_id', H::userId())
                ->update(['notes' => (string) $request->input('notes', '')]);
            return response()->json(['success' => true]);
        } catch (Throwable $e) {
            return $this->fail('Database error: ' . $e->getMessage(), 500);
        }
    }

    // POST /api/delete_receipt.php   {"receipt_id": 1}
    public function destroy(Request $request): JsonResponse
    {
        $id = (int) $request->input('receipt_id', 0);
        if ($id <= 0) {
            return $this->fail('receipt_id is required.', 400);
        }
        try {
            $deleted = Receipt::where('receipt_id', $id)->where('user_id', H::userId())->delete();
            return response()->json(['success' => true, 'deleted' => $deleted]);
        } catch (Throwable $e) {
            return $this->fail('Database error: ' . $e->getMessage(), 500);
        }
    }
}