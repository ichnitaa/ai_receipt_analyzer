
import 'dart:convert';

class ReceiptItem {
  final String name;
  final int qty;
  final double price;

  ReceiptItem({
    required this.name,
    required this.qty,
    required this.price,
  });

  double get total => qty * price;

  // Compatibility helpers
  String get qtyLabel => qty.toString();
  double get lineTotal => total;

  factory ReceiptItem.fromJson(Map<String, dynamic> j) {
    return ReceiptItem(
      name: '${j['name'] ?? ''}',
      qty: int.tryParse('${j['qty'] ?? j['quantity'] ?? 1}') ?? 1,
      price: double.tryParse(
            '${j['price'] ?? j['unit_price'] ?? 0}',
          ) ??
          0,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'qty': qty,
        'price': price,
        'total': total,
      };
}

class Receipt {
  final int? id;
  final String merchant;
  final String address;
  final String date;
  final String notes;
  final List<ReceiptItem> items;
  final double subtotal;
  final double tax;
  final double total;

  Receipt({
    this.id,
    required this.merchant,
    this.address = '',
    required this.date,
    required this.items,
    required this.subtotal,
    required this.tax,
    required this.total,
    this.notes = '',
  });

  String get displayId => id?.toString() ?? 'Not saved';

  factory Receipt.fromJson(Map<String, dynamic> j) {
    final rawItems = j['items'] ?? j['line_items'] ?? [];

    final parsedItems = rawItems is List
        ? rawItems.map((e) {
            if (e is Map<String, dynamic>) {
              return ReceiptItem.fromJson(e);
            }
            if (e is Map) {
              return ReceiptItem.fromJson(
                Map<String, dynamic>.from(e),
              );
            }
            return ReceiptItem(
              name: '',
              qty: 1,
              price: 0,
            );
          }).toList()
        : <ReceiptItem>[];

    return Receipt(
      id: int.tryParse('${j['id'] ?? ''}'),
      merchant: '${j['merchant'] ?? j['merchant_name'] ?? j['vendor'] ?? 'Unknown'}',
      address: '${j['address'] ?? j['merchant_address'] ?? ''}',
      date: '${j['date'] ?? j['receipt_date'] ?? ''}',
      items: parsedItems,
      subtotal: _toDouble(j['subtotal'] ?? j['sub_total']),
      tax: _toDouble(j['tax'] ?? j['tax_amount']),
      total: _toDouble(j['total']),
      notes: '${j['notes'] ?? ''}',
    );
  }

  factory Receipt.fromMap(Map<String, dynamic> m) {
    final rawItems = m['items'];

    final List decodedItems = rawItems is String
        ? jsonDecode(rawItems) as List
        : rawItems is List
            ? rawItems
            : [];

    return Receipt(
      id: int.tryParse('${m['id'] ?? ''}'),
      merchant: '${m['merchant'] ?? 'Unknown'}',
      address: '${m['address'] ?? ''}',
      date: '${m['date'] ?? ''}',
      items: decodedItems.map((e) {
        if (e is Map<String, dynamic>) {
          return ReceiptItem.fromJson(e);
        }
        return ReceiptItem.fromJson(
          Map<String, dynamic>.from(e as Map),
        );
      }).toList(),
      subtotal: _toDouble(m['subtotal']),
      tax: _toDouble(m['tax']),
      total: _toDouble(m['total']),
      notes: '${m['notes'] ?? ''}',
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'merchant': merchant,
        'address': address,
        'date': date,
        'items': jsonEncode(
          items.map((e) => e.toJson()).toList(),
        ),
        'subtotal': subtotal,
        'tax': tax,
        'total': total,
        'notes': notes,
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'merchant': merchant,
        'address': address,
        'date': date,
        'items': items.map((e) => e.toJson()).toList(),
        'subtotal': subtotal,
        'tax': tax,
        'total': total,
        'notes': notes,
      };

  Receipt copyWith({
    int? id,
    String? merchant,
    String? address,
    String? date,
    String? notes,
    List<ReceiptItem>? items,
    double? subtotal,
    double? tax,
    double? total,
  }) {
    return Receipt(
      id: id ?? this.id,
      merchant: merchant ?? this.merchant,
      address: address ?? this.address,
      date: date ?? this.date,
      notes: notes ?? this.notes,
      items: items ?? this.items,
      subtotal: subtotal ?? this.subtotal,
      tax: tax ?? this.tax,
      total: total ?? this.total,
    );
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();

    return double.tryParse(
          '${value ?? 0}'.replaceAll(',', '').replaceAll('\$', ''),
        ) ??
        0;
  }
}
