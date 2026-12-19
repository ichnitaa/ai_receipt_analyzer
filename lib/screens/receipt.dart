double _d(dynamic v) => v == null ? 0.0 : double.tryParse(v.toString()) ?? 0.0;

dynamic _pick(Map<String, dynamic> j, List<String> keys) {
  for (final k in keys) {
    if (j[k] != null) return j[k];
  }
  return null;
}

class ReceiptItem {
  final String name;
  final double quantity;
  final double price; 
  final double lineTotal;

  ReceiptItem({
    required this.name,
    required this.quantity,
    required this.price,
    double? lineTotal,
  }) : lineTotal = lineTotal ?? price * quantity;

  double get qty => quantity;
  double get unitPrice => price;
  String get qtyLabel =>
      quantity % 1 == 0 ? quantity.toInt().toString() : quantity.toString();

  factory ReceiptItem.fromJson(Map<String, dynamic> j) {
    final qRaw = _d(_pick(j, ['quantity', 'qty']));
    final qty = qRaw <= 0 ? 1.0 : qRaw;
    final price = _d(_pick(j, ['unit_price', 'price']));
    final lineRaw = _pick(j, ['line_total']);
    return ReceiptItem(
      name: (_pick(j, ['item_name', 'name']) ?? 'Item').toString(),
      quantity: qty,
      price: price,
      lineTotal: lineRaw == null ? price * qty : _d(lineRaw),
    );
  }

  Map<String, dynamic> toJson() => {
        'item_name': name,
        'quantity': quantity,
        'unit_price': price,
        'line_total': lineTotal,
      };
}

class Receipt {
  final int? id;
  final String merchant;
  final String address;
  final String date;
  final String currency;
  final String notes;
  final String? receiptNumber;
  final String? category;
  final String? fileToken;
  final String? originalFileName;
  final List<ReceiptItem> items;
  final double subtotal;
  final double tax;
  final double total;

  const Receipt({
    this.id,
    required this.merchant,
    this.address = '',
    this.date = '',
    this.currency = 'USD',
    this.notes = '',
    this.receiptNumber,
    this.category,
    this.fileToken,
    this.originalFileName,
    this.items = const [],
    this.subtotal = 0,
    this.tax = 0,
    required this.total,
  });

  String get displayId =>
      id == null ? '-' : '#R-${id.toString().padLeft(6, '0')}';

  factory Receipt.fromJson(Map<String, dynamic> j) {
    final rawDate = (_pick(j, ['receipt_date', 'date']) ?? '').toString();
    final rawItems = j['items'];
    final rawId = _pick(j, ['receipt_id', 'id']);

    return Receipt(
      id: rawId == null ? null : int.tryParse(rawId.toString()),
      merchant:
          (_pick(j, ['merchant_name', 'merchant']) ?? 'Unknown').toString(),
      address: (_pick(j, ['merchant_address', 'address']) ?? '').toString(),
      date: rawDate.length >= 16 ? rawDate.substring(0, 16) : rawDate,
      currency: (j['currency_code'] ?? 'USD').toString(),
      notes: (j['notes'] ?? '').toString(),
      receiptNumber: j['receipt_number']?.toString(),
      category: j['category']?.toString(),
      fileToken: j['file_token']?.toString(),
      originalFileName: j['original_file_name']?.toString(),
      items: rawItems is List
          ? rawItems
              .whereType<Map>()
              .map((e) => ReceiptItem.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : <ReceiptItem>[],
      subtotal: _d(j['subtotal']),
      tax: _d(_pick(j, ['tax_amount', 'tax'])),
      total: _d(_pick(j, ['total_amount', 'total'])),
    );
  }


  Map<String, dynamic> toJson() => {
        'merchant_name': merchant,
        'merchant_address': address,
        'receipt_number': receiptNumber,
        'receipt_date': date.isEmpty ? null : date,
        'currency_code': currency,
        'category': category,
        'subtotal': subtotal,
        'tax_amount': tax,
        'total_amount': total,
        'notes': notes,
        'file_token': fileToken,
        'original_file_name': originalFileName,
        'items': items.map((e) => e.toJson()).toList(),
      };

  Receipt copyWith({int? id, String? notes}) => Receipt(
        id: id ?? this.id,
        merchant: merchant,
        address: address,
        date: date,
        currency: currency,
        notes: notes ?? this.notes,
        receiptNumber: receiptNumber,
        category: category,
        fileToken: fileToken,
        originalFileName: originalFileName,
        items: items,
        subtotal: subtotal,
        tax: tax,
        total: total,
      );
}