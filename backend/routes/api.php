<?php

use App\Http\Controllers\AnalyzeReceiptController;
use App\Http\Controllers\ReceiptController;
use App\Http\Controllers\AuthController;
use Illuminate\Support\Facades\Route;

// Same endpoint names as the old PHP backend, so Flutter only needs the new base URL:
//   http://YOUR-MAC-IP:8000/api
Route::get('health.php', [ReceiptController::class, 'health']);
Route::get('list_receipts.php', [ReceiptController::class, 'index']);
Route::match(['get', 'post'], 'get_receipt.php', [ReceiptController::class, 'show']);
Route::post('analyze_receipt.php', AnalyzeReceiptController::class);
Route::post('save_receipt.php', [ReceiptController::class, 'store']);
Route::post('update_receipt.php', [ReceiptController::class, 'updateNotes']);
Route::post('update_notes.php', [ReceiptController::class, 'updateNotes']);
Route::post('delete_receipt.php', [ReceiptController::class, 'destroy']);
Route::post('signup.php', [AuthController::class, 'signup']);
Route::post('signuo.php', [AuthController::class, 'signup']);
Route::post('login.php', [AuthController::class, 'login']);
Route::get('me.php', [AuthController::class, 'me']);
Route::post('logout.php', [AuthController::class, 'logout']);
Route::post('update_profile.php', [AuthController::class, 'updateProfile']);
Route::post('change_password.php', [AuthController::class, 'changePassword']);