import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'auth_service.dart';

/// Communicates with Laravel API.
///
/// iOS Simulator:
/// Use http://127.0.0.1:8000/api
///
/// Physical iPhone:
/// Use Mac LAN IP (ipconfig getifaddr en0), e.g. http://192.168.x.x:8000/api
///
/// Override without editing code:
/// flutter run --dart-define=RECEIPT_API_BASE_URL=http://192.168.x.x:8000/api

class ReceiptApiService {
  ReceiptApiService._();

  static final ReceiptApiService instance = ReceiptApiService._();

  final ValueNotifier<int> changes = ValueNotifier<int>(0);

  static const String _configuredBaseUrl = String.fromEnvironment(
    'RECEIPT_API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api',
  );

  String get _baseUrl =>
      _configuredBaseUrl.replaceFirst(RegExp(r'/$'), '');

  Uri _uri(String path) => Uri.parse('$_baseUrl/$path');

  Exception _timeoutError() {
    return Exception(
      'Cannot reach server at $_baseUrl. '
      'Check that the backend is running and the base URL is correct.',
    );
  }

  /// Analyze receipt image
  Future<Map<String, dynamic>> analyzeReceipt(XFile image) async {
    final fileSize = await image.length();

    if (fileSize == 0) {
      throw Exception('The selected image is empty.');
    }

    if (fileSize > 10 * 1024 * 1024) {
      throw Exception('The image must be smaller than 10 MB.');
    }

    final request = http.MultipartRequest(
      'POST',
      _uri('analyze_receipt.php'),
    );

    request.headers['Accept'] = 'application/json';

    final token = await AuthService.instance.getToken();

    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.files.add(
      await http.MultipartFile.fromPath(
        'image',
        image.path,
        filename: image.name,
      ),
    );

    late http.Response response;

    try {
      final streamed = await request.send().timeout(
            const Duration(seconds: 120),
          );

      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw _timeoutError();
    }

    final body = _decodeObject(response.body);

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        body['success'] != true) {
      throw Exception(
        body['message']?.toString() ??
            'Receipt analysis failed (HTTP ${response.statusCode}).',
      );
    }

    return body;
  }

  /// Save receipt
  Future<Map<String, dynamic>> saveReceipt(
    Map<String, dynamic> payloadData, {
    required String fileToken,
    required String originalFileName,
    required Map<String, dynamic> data,
    String extractionMethod = 'ai',
  }) async {
    final payload = <String, dynamic>{
      ...data,
      'file_token': fileToken,
      'original_file_name': originalFileName,
      'extraction_method': extractionMethod,
    };

    return _postJson(
      'save_receipt.php',
      payload,
      'Could not save receipt',
    );
  }

  /// Get all receipts
  Future<List<Map<String, dynamic>>> getReceipts() async {
    final user = await AuthService.instance.currentUser();

    if (user == null) {
      return <Map<String, dynamic>>[];
    }

    late http.Response response;

    try {
      response = await http
          .get(
            _uri('list_receipts.php'),
            headers: await _authHeaders(),
          )
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw _timeoutError();
    }

    final body = _decodeObject(response.body);

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Could not load receipts.',
      );
    }

    final rows = body['receipts'];

    if (rows is! List) {
      return <Map<String, dynamic>>[];
    }

    return rows
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
  }

  /// Delete receipt
  Future<void> deleteReceipt(int id) async {
    await _postJson(
      'delete_receipt.php',
      {'receipt_id': id},
      'Could not delete receipt',
    );
  }

  /// Update receipt notes
  Future<void> updateNotes(int id, String notes) async {
    await _postJson(
      'update_notes.php',
      {
        'receipt_id': id,
        'notes': notes,
      },
      'Could not update notes',
    );
  }

  /// Authentication headers
  ///
  /// Uses the token saved by AuthService if available.
  Future<Map<String, String>> _authHeaders() async {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json; charset=utf-8',
    };

    final token = await AuthService.instance.getToken();

    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    return headers;
  }

  /// POST JSON request
  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, dynamic> payload,
    String fallbackMessage,
  ) async {
    late http.Response response;

    try {
      response = await http
          .post(
            _uri(path),
            headers: await _authHeaders(),
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw _timeoutError();
    }

    final body = _decodeObject(response.body);

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        body['success'] != true) {
      throw Exception(
        body['message']?.toString() ??
            '$fallbackMessage (HTTP ${response.statusCode}).',
      );
    }

    changes.value++;

    return body;
  }

  /// Decode API JSON response
  Map<String, dynamic> _decodeObject(String text) {
    dynamic decoded;

    try {
      decoded = jsonDecode(text);
    } on FormatException {
      final preview = text.substring(
        0,
        text.length.clamp(0, 300).toInt(),
      );

      throw Exception(
        'API returned an invalid response: $preview',
      );
    }

    if (decoded is! Map) {
      throw Exception(
        'API response should be a JSON object.',
      );
    }

    return Map<String, dynamic>.from(decoded);
  }

  /// Clear local service state
  Future<void> clear() async {
    changes.value++;
  }

  /// Get all receipt data
  Future<Object?> all() async {
    return getReceipts();
  }
}