
import 'package:flutter/material.dart';

import '../services/pdf_export_service.dart';
import '../l10n/strings.dart';

const Color primaryBlue = Color(0xFF303FEA);

class ReceiptDetailScreen extends StatefulWidget {
  final Map<String, dynamic> receiptData;

  const ReceiptDetailScreen({
    super.key,
    required this.receiptData,
  });

  @override
  State<ReceiptDetailScreen> createState() =>
      _ReceiptDetailScreenState();
}

class _ReceiptDetailScreenState extends State<ReceiptDetailScreen> {
  Map<String, dynamic> get receiptData => widget.receiptData;

  String _text(dynamic value) => value?.toString() ?? '';

  String _money(double amount) =>
      '\$${amount.toStringAsFixed(2)}';

  double _parse(dynamic value, [double fallback = 0.0]) {
    if (value is num) return value.toDouble();

    final text = _text(value).replaceAll(',', '').replaceAll('\$', '').trim();

    return double.tryParse(text) ?? fallback;
  }

  bool get _isDark =>
      Theme.of(context).brightness == Brightness.dark;

  Color get _backgroundColor => _isDark
      ? const Color(0xFF10131C)
      : const Color(0xFFF5F6FF);

  Color get _cardColor =>
      _isDark ? const Color(0xFF1C2230) : Colors.white;

  Color get _textColor =>
      _isDark ? Colors.white : const Color(0xFF20243A);

  @override
  void initState() {
    super.initState();
    lang.addListener(_onLanguageChanged);
  }

  @override
  void dispose() {
    lang.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _exportPdf() async {
    try {
      await PdfExportService.generateAndExportPdf(receiptData);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t('PDF exported successfully')),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${t('PDF export failed')}: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _cardColor,
          title: Text(
            t('Delete Receipt'),
            style: TextStyle(color: _textColor),
          ),
          content: Text(
            t('Are you sure you want to delete this receipt?'),
            style: TextStyle(color: _textColor),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: Text(t('Cancel')),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: Text(
                t('Delete'),
                style: const TextStyle(
                  color: Colors.redAccent,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t('Delete function is not connected yet'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = receiptData['items'] is List
        ? receiptData['items'] as List
        : <dynamic>[];

    final subtotal = _parse(
      receiptData['subtotal'],
      items.fold<double>(0.0, (sum, item) {
        if (item is! Map) return sum;

        final qty = _parse(
          item['quantity'] ?? item['qty'],
          1.0,
        );

        final price = _parse(
          item['unit_price'] ?? item['price'],
        );

        return sum + (qty * price);
      }),
    );

    final tax = _parse(
      receiptData['tax'],
      subtotal * 0.07,
    );

    final discount = _parse(receiptData['discount']);
    final tip = _parse(receiptData['tip']);

    final total = _parse(
      receiptData['total'],
      subtotal + tax + tip - discount,
    );

    final merchantName =
        _text(receiptData['merchant_name']).isEmpty
            ? 'ABC Supermarket'
            : _text(receiptData['merchant_name']);

    final receiptDate =
        _text(receiptData['receipt_date']).isEmpty
            ? '2026-09-20 14:32'
            : _text(receiptData['receipt_date']);

    final receiptId =
        _text(receiptData['receipt_id']).isEmpty
            ? '#R-000245'
            : '#${receiptData['receipt_id']}';

    final merchantAddress =
        _text(receiptData['merchant_address']).isEmpty
            ? '123 Main Street, Phnom Penh'
            : _text(receiptData['merchant_address']);

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        foregroundColor: _textColor,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          t('Receipt Detail'),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: _textColor,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 25),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 17,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF829AF5),
                    Color(0xFF193AAB),
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 6,
                    children: [
                      Text(
                        merchantName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.check,
                              size: 12,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              t('Saved'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    merchantAddress,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: _cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.grey.withOpacity(0.15),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      _infoLabel(
                        Icons.calendar_today_outlined,
                        'Date',
                      ),
                      Flexible(
                        child: Text(
                          receiptDate,
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            fontSize: 13,
                            color: _textColor,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const Divider(height: 18),
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      _infoLabel(
                        Icons.description_outlined,
                        'Receipt ID',
                      ),
                      Text(
                        receiptId,
                        style: TextStyle(
                          fontSize: 13,
                          color: _textColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),

                  const Divider(height: 18),

                  _infoLabel(
                    Icons.shopping_bag_outlined,
                    'Items',
                  ),

                  const SizedBox(height: 12),

                  if (items.isEmpty)
                    Text(
                      t('No receipt items available'),
                      style: TextStyle(
                        color: _isDark
                            ? Colors.white60
                            : Colors.black54,
                      ),
                    )
                  else
                    ...items.map((item) {
                      if (item is! Map) {
                        return const SizedBox.shrink();
                      }

                      final name = _text(
                        item['item_name'] ?? item['name'],
                      );

                      final qty = _parse(
                        item['quantity'] ?? item['qty'],
                        1.0,
                      );

                      final price = _parse(
                        item['unit_price'] ?? item['price'],
                      );

                      final qtyText =
                          qty.truncateToDouble() == qty
                              ? qty.toStringAsFixed(0)
                              : qty.toStringAsFixed(1);

                      return Padding(
                        padding: const EdgeInsets.only(
                          bottom: 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                name,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: _textColor,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                qtyText,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: _textColor,
                                ),
                              ),
                            ),
                            Text(
                              _money(price),
                              style: TextStyle(
                                fontSize: 13,
                                color: _textColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),

                  const Divider(height: 20),
                  _priceRow('Subtotal', subtotal),

                  const SizedBox(height: 8),

                  _priceRow('Tax', tax),

                  if (discount > 0) ...[
                    const SizedBox(height: 8),
                    _priceRow(
                      'Discount',
                      discount,
                      color: Colors.green,
                      prefix: '-',
                    ),
                  ],

                  if (tip > 0) ...[
                    const SizedBox(height: 8),
                    _priceRow('Tip', tip),
                  ],

                  const Divider(height: 20),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: _isDark
                          ? const Color(0xFF303D68)
                          : const Color(0xFFDCE4FF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          t('Total'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF172044),
                          ),
                        ),
                        Text(
                          _money(total),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF172044),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _exportPdf,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                      ),
                      side: BorderSide(
                        color: Colors.grey.withOpacity(0.3),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    icon: Icon(
                      Icons.download_outlined,
                      size: 18,
                      color: _isDark
                          ? Colors.white
                          : Colors.black87,
                    ),
                    label: Text(
                      t('Export(PDF)'),
                      style: TextStyle(
                        color: _isDark
                            ? Colors.white
                            : Colors.black87,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _confirmDelete,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                      ),
                      side: const BorderSide(
                        color: Colors.redAccent,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: Colors.redAccent,
                    ),
                    label: Text(
                      t('Delete'),
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoLabel(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 20,
          color: Colors.grey,
        ),
        const SizedBox(width: 12),
        Text(
          t(label),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: _textColor,
          ),
        ),
      ],
    );
  }

  Widget _priceRow(
    String label,
    double amount, {
    Color? color,
    String prefix = '',
  }) {
    final rowColor = color ?? _textColor;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          t(label),
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: rowColor,
          ),
        ),
        Text(
          '$prefix${_money(amount)}',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: rowColor,
          ),
        ),
      ],
    );
  }
}
