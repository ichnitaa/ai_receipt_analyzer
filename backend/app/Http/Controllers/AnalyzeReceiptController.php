<?php

namespace App\Http\Controllers;

use App\Services\ReceiptAnalyzer;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Throwable;

class AnalyzeReceiptController extends Controller
{
    // POST /api/analyze_receipt.php   (multipart field: image)
    public function __invoke(Request $request, ReceiptAnalyzer $analyzer): JsonResponse
    {
        try {
            return response()->json($analyzer->analyze($request->file('image')));
        } catch (Throwable $e) {
            // Real reason goes to storage/logs/laravel.log so we can debug it.
            Log::error('Analyze receipt failed: ' . $e->getMessage(), [
                'exception' => get_class($e),
                'file' => $e->getFile(),
                'line' => $e->getLine(),
            ]);

            $code = (int) $e->getCode();
            if ($code < 400 || $code > 599) {
                $code = 500;
            }

            return response()->json([
                'success' => false,
                'message' => $e->getMessage(),
            ], $code);
        }
    }
}