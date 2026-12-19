<?php

namespace App\Services;

use App\Support\ReceiptHelpers as H;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Http;
use Illuminate\Http\Client\ConnectionException;
use RuntimeException;
use Symfony\Component\Process\Process;

/**
 * Port of the old analyze_receipt.php:
 * image -> (Claude vision | Tesseract OCR) -> structured JSON.
 * Errors are thrown as RuntimeException(message, httpStatus).
 */
class ReceiptAnalyzer
{
    private const EXT_MAP = [
        'image/jpeg' => 'jpg',
        'image/png' => 'png',
        'image/webp' => 'webp',
        'image/gif' => 'gif',
    ];

    public static function uploadDir(): string
    {
        return storage_path('app/uploads');
    }

    public function analyze(?UploadedFile $file): array
    {
        if (!$file || !$file->isValid()) {
            $code = $file ? $file->getError() : 'none';
            throw new RuntimeException("Image upload failed (code $code).", 400);
        }
        if ($file->getSize() > 10 * 1024 * 1024) {
            throw new RuntimeException('Image must be smaller than 10 MB.', 413);
        }

        $mime = (string) $file->getMimeType();
        if (!isset(self::EXT_MAP[$mime])) {
            throw new RuntimeException("Unsupported image type: $mime. Use JPG or PNG.", 415);
        }

        $dir = self::uploadDir();
        if (!is_dir($dir)) {
            mkdir($dir, 0777, true);
        }
        $token = bin2hex(random_bytes(16));
        $originalName = $file->getClientOriginalName();
        $file->move($dir, $token . '.' . self::EXT_MAP[$mime]);
        $stored = $dir . '/' . $token . '.' . self::EXT_MAP[$mime];

        $apiKey = (string) env('ANTHROPIC_API_KEY', '');
        $hasRealKey = (bool) preg_match('/^sk-ant-[A-Za-z0-9_\-]{40,}$/', $apiKey);

        if ($hasRealKey) {
            $data = $this->analyzeWithClaude($stored, $mime, $apiKey);
            $method = 'ai';
        } else {
            $data = $this->parseReceiptText($this->runTesseract($stored));
            $method = 'ocr';
        }

        $items = [];
        foreach (($data['items'] ?? []) as $it) {
            $items[] = [
                'item_name' => H::txt($it['item_name'] ?? '', 200) ?? 'Item',
                'quantity' => max(0.001, (float) ($it['quantity'] ?? 1)),
                'unit_price' => H::cleanMoney($it['unit_price'] ?? 0),
                'line_total' => H::cleanMoney($it['line_total'] ?? 0),
            ];
        }

        $cur = strtoupper(substr(preg_replace('/[^A-Za-z]/', '', (string) ($data['currency_code'] ?? 'USD')), 0, 3));
        if (strlen($cur) !== 3) {
            $cur = 'USD';
        }

        $date = $data['receipt_date'] ?? null;
        if ($date !== null && !preg_match('/^\d{4}-\d{2}-\d{2}$/', (string) $date)) {
            $date = null;
        }
        // A receipt cannot be dated in the future: treat it as an OCR misread.
        if ($date !== null && $date > date('Y-m-d', strtotime('+1 day'))) {
            $date = null;
        }

        return [
            'success' => true,
            'method' => $method,
            'file_token' => $token,
            'original_file_name' => $originalName,
            'data' => [
                'merchant_name' => H::txt($data['merchant_name'] ?? '', 200) ?? '',
                'merchant_address' => H::txt($data['merchant_address'] ?? null, 300),
                'merchant_phone' => H::txt($data['merchant_phone'] ?? null, 50),
                'receipt_number' => H::txt($data['receipt_number'] ?? null, 100),
                'receipt_date' => $date,
                'currency_code' => $cur,
                'subtotal' => H::cleanMoney($data['subtotal'] ?? 0),
                'tax_amount' => H::cleanMoney($data['tax_amount'] ?? 0),
                'discount_amount' => H::cleanMoney($data['discount_amount'] ?? 0),
                'tip_amount' => H::cleanMoney($data['tip_amount'] ?? 0),
                'total_amount' => H::cleanMoney($data['total_amount'] ?? 0),
                'payment_method' => H::txt($data['payment_method'] ?? null, 50),
                'category' => H::txt($data['category'] ?? 'Others', 80) ?? 'Others',
                'items' => $items,
            ],
        ];
    }

    private static function toNumber(string $s): float
    {
        return (float) str_replace(',', '', $s);
    }

    private function analyzeWithClaude(string $path, string $mime, string $apiKey): array
    {
        $prompt = <<<'TXT'
Extract this receipt/invoice. Reply with ONLY a JSON object, no markdown:
{"merchant_name": string, "merchant_address": string or null, "merchant_phone": string or null,
 "receipt_number": string or null, "receipt_date": "YYYY-MM-DD" or null,
 "currency_code": 3-letter ISO code such as USD or KHR,
 "subtotal": number, "tax_amount": number, "discount_amount": number, "tip_amount": number, "total_amount": number,
 "payment_method": string or null,
 "category": one of "Shopping", "Food & Drink", "Utilities", "Others",
 "items": [{"item_name": string, "quantity": number, "unit_price": number, "line_total": number}]}
Use 0 for missing numbers and never negative numbers. Keep item names in the original language.
TXT;

        $payload = [
            'model' => env('ANTHROPIC_MODEL', 'claude-sonnet-5-5'),
            'max_tokens' => 2000,
            'messages' => [[
                'role' => 'user',
                'content' => [
                    ['type' => 'image', 'source' => [
                        'type' => 'base64',
                        'media_type' => $mime,
                        'data' => base64_encode((string) file_get_contents($path)),
                    ]],
                    ['type' => 'text', 'text' => $prompt],
                ],
            ]],
        ];

        try {
            $response = Http::timeout(100)
                ->withHeaders([
                    'x-api-key' => $apiKey,
                    'anthropic-version' => '2023-06-01',
                ])
                ->post('https://api.anthropic.com/v1/messages', $payload);
        } catch (ConnectionException $e) {
            throw new RuntimeException('Cannot reach AI service: ' . $e->getMessage(), 502);
        }

        if ($response->status() !== 200) {
            $msg = $response->json('error.message') ?? ('HTTP ' . $response->status());
            throw new RuntimeException('AI error: ' . $msg, 502);
        }

        $text = trim((string) ($response->json('content.0.text') ?? ''));
        $text = preg_replace('/^```(?:json)?\s*|\s*```$/i', '', $text);
        $data = json_decode($text, true);
        if (!is_array($data)) {
            throw new RuntimeException('Could not read the receipt. Try a clearer photo.', 422);
        }
        return $data;
    }

    private function runTesseract(string $path): string
    {
        $bin = (string) env('TESSERACT_BIN', 'tesseract');
        if (!str_contains($bin, '/')) {
            foreach (['/opt/homebrew/bin/tesseract', '/usr/local/bin/tesseract'] as $candidate) {
                if (is_file($candidate)) {
                    $bin = $candidate;
                    break;
                }
            }
        }
        $lang = (string) env('TESSERACT_LANG', 'eng');

        $process = new Process([$bin, $path, 'stdout', '-l', $lang, '--psm', '6']);
        $process->setTimeout(90);
        try {
            $process->run();
        } catch (\Throwable $e) {
            throw new RuntimeException('Tesseract is not available. Install it with: brew install tesseract', 500);
        }
        if (!$process->isSuccessful()) {
            throw new RuntimeException(
                'Tesseract is not available. Install it with: brew install tesseract  (details: '
                . mb_substr(trim($process->getErrorOutput() . ' ' . $process->getOutput()), 0, 150) . ')',
                500
            );
        }
        return $process->getOutput();
    }

    private function parseReceiptText(string $text): array
    {
        $lines = array_values(array_filter(array_map('trim', preg_split('/\R/u', $text) ?: []), fn($l) => $l !== ''));

        $merchant = '';
        foreach ($lines as $l) {
            if (preg_match('/\p{L}{3,}/u', $l)) { $merchant = $l; break; }
        }
        $phone = null;
        if (preg_match('/\(?\d{3}\)?[\s\-.]?\d{3}[\s\-.]?\d{4}/', $text, $m)) $phone = $m[0];

        $number = null;
        if (preg_match('/(?:CHK|INV|INVOICE|RECEIPT|ORDER)\s*(?:NO\.?|#)?\s*[:#]?\s*([A-Za-z0-9\-]+)/i', $text, $m)) $number = $m[1];

        $payment = null;
        if (preg_match('/\b(visa|mastercard|master card|amex|cash|aba|khqr)\b/i', $text, $m)) $payment = ucfirst(strtolower($m[1]));

        $date = null;
        if (preg_match('/\b(\d{4})-(\d{2})-(\d{2})\b/', $text, $m) && checkdate((int)$m[2], (int)$m[3], (int)$m[1])) {
            $date = "$m[1]-$m[2]-$m[3]";
        } elseif (preg_match('/\b(\d{1,2})[\/.\-](\d{1,2})[\/.\-](\d{2,4})\b/', $text, $m)) {
            $a = (int)$m[1]; $b = (int)$m[2]; $y = (int)$m[3];
            if ($y < 100) $y += 2000;
            if ($b > 12 && $a <= 12) { $month = $a; $day = $b; } else { $day = $a; $month = $b; }
            if (checkdate($month, $day, $y)) $date = sprintf('%04d-%02d-%02d', $y, $month, $day);
        }

        $currency = preg_match('/៛|\bKHR\b|riel/iu', $text) ? 'KHR' : 'USD';

        $subtotal = 0.0; $tax = 0.0; $total = 0.0; $discount = 0.0; $tip = 0.0;
        $items = [];
        $skip = '/\b(card|visa|master\s*card|mastercard|amex|cash|change|auth|payment|tender|thank|balance|amount\s*due)\b/i';

        foreach ($lines as $l) {
            if (!preg_match_all('/\d[\d,]*\.\d{2}/', $l, $nums) || !$nums[0]) continue;
            $amount = self::toNumber(end($nums[0]));

            if (preg_match('/sub\s*-?\s*total/i', $l)) { $subtotal = $amount; continue; }
            if (preg_match('/\b(tax|vat)\b/i', $l))     { $tax = $amount; continue; }
            if (preg_match('/discount|promo/i', $l))    { $discount = $amount; continue; }
            if (preg_match('/\btip\b/i', $l))           { $tip = $amount; continue; }
            if (preg_match('/\b(total|amount\s*due|balance\s*due)\b/i', $l)) { $total = $amount; continue; }
            if (preg_match($skip, $l)) continue;

            if (preg_match('/^(.*?\p{L}.*?)\s+[\$៛]?\s*\d[\d,]*\.\d{2}\s*[A-Za-z]?\s*$/u', $l, $m)) {
                $name = trim($m[1], " \t$-:");
                $qty = 1.0;
                if (preg_match('/^(\d+)\s*[xX]\s*(.+)$/u', $name, $q)) {
                    $qty = max(1.0, (float)$q[1]);
                    $name = trim($q[2]);
                }
                if ($name === '') continue;
                $items[] = [
                    'item_name'  => mb_substr($name, 0, 200),
                    'quantity'   => $qty,
                    'unit_price' => round($amount / $qty, 2),
                    'line_total' => $amount,
                ];
            }
        }

        $sum = array_sum(array_column($items, 'line_total'));
        if ($subtotal <= 0 && $sum > 0) $subtotal = round($sum, 2);
        if ($total <= 0) $total = round($subtotal + $tax + $tip - $discount, 2);

        $category = 'Others';
        if (preg_match('/coffee|cafe|caf\x{00e9}|restaurant|food|burger|pizza|bar\b|bakery|starbucks|muffin|tea\b/iu', $text)) $category = 'Food & Drink';
        elseif (preg_match('/electric|water bill|internet|utility|phone bill|ewc|edc/i', $text)) $category = 'Utilities';
        elseif (preg_match('/mart|market|store|shop|supermarket|mall/i', $text)) $category = 'Shopping';

        return [
            'merchant_name'    => $merchant,
            'merchant_address' => null,
            'merchant_phone'   => $phone,
            'receipt_number'   => $number,
            'receipt_date'     => $date,
            'currency_code'    => $currency,
            'subtotal'         => $subtotal,
            'tax_amount'       => $tax,
            'discount_amount'  => $discount,
            'tip_amount'       => $tip,
            'total_amount'     => $total,
            'payment_method'   => $payment,
            'category'         => $category,
            'items'            => $items,
        ];
    }
}