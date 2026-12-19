
import 'package:flutter/material.dart';
import '../l10n/strings.dart';
import '../services/receipt_api_service.dart';
import 'receipt_detail_screen.dart';

const Color primaryBlue = Color(0xFF303FEA);
const Color lightBlue = Color(0xFF4776F5);

class AiResultScreen extends StatefulWidget {
  final Map<String, dynamic> receiptData;

  const AiResultScreen({
    super.key,
    required this.receiptData,
  });

  @override
  State<AiResultScreen> createState() => _AiResultScreenState();
}

class _AiResultScreenState extends State<AiResultScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _merchantController;
  late final TextEditingController _dateController;
  late final TextEditingController _taxController;
  late final TextEditingController _discountController;
  late final TextEditingController _tipController;
  late final TextEditingController _notesController;
  late final TextEditingController _paymentController;

  final List<Map<String, dynamic>> _items = [];

  bool _isSaving = false;
  String _currency = 'USD';

  @override
  void initState() {
    super.initState();

    lang.addListener(_onLanguageChanged);

    final data = widget.receiptData;

    _merchantController = TextEditingController(
      text: _text(data['merchant_name'] ?? data['merchant']),
    );

    _dateController = TextEditingController(
      text: _formatDate(data['receipt_date'] ?? data['date']),
    );

    _taxController = TextEditingController(
      text: _numberText(data['tax_amount'] ?? data['tax']),
    );

    _discountController = TextEditingController(
      text: _numberText(data['discount_amount']),
    );

    _tipController = TextEditingController(
      text: _numberText(data['tip_amount']),
    );

    _notesController = TextEditingController(
      text: _text(data['notes']),
    );

    _paymentController = TextEditingController(
      text: _text(data['payment_method']),
    );

    _currency = _text(data['currency_code']).isEmpty
        ? 'USD'
        : _text(data['currency_code']).toUpperCase();

    _loadItems(data['items']);
  }

  void _onLanguageChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    lang.removeListener(_onLanguageChanged);

    _merchantController.dispose();
    _dateController.dispose();
    _taxController.dispose();
    _discountController.dispose();
    _tipController.dispose();
    _notesController.dispose();
    _paymentController.dispose();

    super.dispose();
  }

  String _text(dynamic value) => value?.toString() ?? '';

  double _number(dynamic value) {
    if (value is num) return value.toDouble();

    return double.tryParse(
          _text(value).replaceAll(',', '').trim(),
        ) ??
        0;
  }

  String _numberText(dynamic value) {
    return _number(value).toStringAsFixed(2);
  }

  String _formatDate(dynamic value) {
    final date = _text(value).trim();

    if (date.isEmpty) {
      final now = DateTime.now();
      return '${now.year.toString().padLeft(4, '0')}-'
          '${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')}';
    }

    return date.split(RegExp(r'[ T]')).first;
  }

  String get _apiDate {
    return _dateController.text.trim().split(RegExp(r'[ T]')).first;
  }

  String _money(double amount) {
    final symbol = _currency == 'KHR'
        ? '៛'
        : _currency == 'THB'
            ? '฿'
            : _currency == 'USD'
                ? '\$'
                : '$_currency ';

    return '$symbol${amount.toStringAsFixed(2)}';
  }

  void _showMessage(
    String message, {
    bool success = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? Colors.green : Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  

  void _loadItems(dynamic rawItems) {
    if (rawItems is! List) return;

    for (final raw in rawItems) {
      if (raw is! Map) continue;

      final item = Map<String, dynamic>.from(raw);

      _items.add({
        'name': _text(
          item['item_name'] ??
              item['name'] ??
              item['description'],
        ),
        'qty': _number(
          item['quantity'] ?? item['qty'] ?? 1,
        ).toString(),
        'price': _number(
          item['unit_price'] ?? item['price'],
        ).toString(),
      });
    }
  }

  void _addItem() {
    setState(() {
      _items.add({
        'name': '',
        'qty': '1',
        'price': '0.00',
      });
    });
  }

  void _removeItem(int index) {
    if (_items.length <= 1) {
      _showMessage(t('At least one item is required.'));
      return;
    }

    setState(() {
      _items.removeAt(index);
    });
  }

  double get _subtotal {
    double total = 0;

    for (final item in _items) {
      total += _number(item['qty']) * _number(item['price']);
    }

    return double.parse(total.toStringAsFixed(2));
  }

  double get _tax => _number(_taxController.text);

  double get _discount => _number(_discountController.text);

  double get _tip => _number(_tipController.text);

  double get _total {
    return (_subtotal + _tax - _discount + _tip)
        .clamp(0, double.infinity)
        .toDouble();
  }

  Map<String, dynamic> _buildReceiptPayload() {
    return {
      'merchant_name': _merchantController.text.trim(),
      'receipt_date': _apiDate,
      'currency_code': _currency,
      'items': _items.map((item) {
        final qty = _number(item['qty']);
        final price = _number(item['price']);

        return {
          'item_name': _text(item['name']).trim(),
          'quantity': qty,
          'unit_price': price,
          'line_total': double.parse(
            (qty * price).toStringAsFixed(2),
          ),
        };
      }).toList(),
      'subtotal': _subtotal,
      'tax_amount': _tax,
      'discount_amount': _discount,
      'tip_amount': _tip,
      'total_amount': _total,
      'payment_method': _paymentController.text.trim(),
      'notes': _notesController.text.trim(),
      'category': widget.receiptData['category'],
      'receipt_number': widget.receiptData['receipt_number'],
      'merchant_address': widget.receiptData['merchant_address'],
      'merchant_phone': widget.receiptData['merchant_phone'],
    };
  }

  bool _isValidDate(String value) {
    final parsed = DateTime.tryParse(value);

    return parsed != null &&
        parsed.toString().substring(0, 10) == value;
  }

  Future<void> _saveReceipt() async {
    if (_isSaving) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (_merchantController.text.trim().isEmpty) {
      _showMessage(t('Please enter merchant name.'));
      return;
    }

    if (!_isValidDate(_apiDate)) {
      _showMessage(t('Please enter date in YYYY-MM-DD format.'));
      return;
    }

    if (_items.isEmpty) {
      _showMessage(t('Please add at least one receipt item.'));
      return;
    }

    for (final item in _items) {
      if (_text(item['name']).trim().isEmpty) {
        _showMessage(t('Please enter all item names.'));
        return;
      }

      final qty = _number(item['qty']);
      final price = _number(item['price']);

      if (qty <= 0 || price < 0) {
        _showMessage(t('Please enter valid quantity and price.'));
        return;
      }
    }

    if (_tax < 0 || _discount < 0 || _tip < 0) {
      _showMessage(t('Tax, discount and tip cannot be negative.'));
      return;
    }

    if (_discount > _subtotal + _tax + _tip) {
      _showMessage(t('Discount is greater than the receipt amount.'));
      return;
    }

    final fileToken = _text(
      widget.receiptData['file_token'],
    ).trim();

    if (!RegExp(r'^[a-f0-9]{32}$').hasMatch(fileToken)) {
      _showMessage(
        t('Receipt file token is missing or invalid. Please scan again.'),
      );
      return;
    }

    final originalFileName = _text(
      widget.receiptData['original_file_name'] ??
          widget.receiptData['file_name'] ??
          'receipt',
    );

    setState(() {
      _isSaving = true;
    });

    try {
      final payloadData = _buildReceiptPayload();

      final result =
          await ReceiptApiService.instance.saveReceipt(
        payloadData,
        fileToken: fileToken,
        originalFileName: originalFileName,
        data: payloadData,
        extractionMethod: 'ai',
      );

      if (!mounted) return;

      if (result['success'] == true) {
        final receiptId = result['receipt_id'];

        if (receiptId == null) {
          _showMessage(
            t('Receipt saved, but server did not return receipt ID.'),
            success: true,
          );
          return;
        }

        final receiptIdText =
            '#R-${receiptId.toString().padLeft(6, '0')}';

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ReceiptDetailScreen(
              receiptData: {
                ...payloadData,
                'receipt_id': receiptIdText,
                'id': receiptId,
              },
            ),
          ),
        );
      } else {
        _showMessage(
          _text(result['message']).isNotEmpty
              ? _text(result['message'])
              : t('Unable to save receipt.'),
        );
      }
    } catch (e) {
      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }
  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: primaryBlue.withOpacity(0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          TextFormField(
            controller: _merchantController,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF20243A),
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: t('Enter Merchant Name'),
              hintStyle: const TextStyle(color: Colors.grey),
              isDense: true,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            t('Review your receipt information'),
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({
    required Widget child,
    required Color cardColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.grey.withOpacity(0.15),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 9,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildDateField(Color textColor) {
    return Row(
      children: [
        const Icon(
          Icons.calendar_today_outlined,
          size: 20,
          color: Colors.grey,
        ),
        const SizedBox(width: 12),
        Text(
          t('Date'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextFormField(
            controller: _dateController,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 13,
              color: textColor,
            ),
            decoration: const InputDecoration(
              border: InputBorder.none,
              isDense: true,
              hintText: 'YYYY-MM-DD',
            ),
          ),
        ),
      ],
    );
  }
  Widget _buildItemRow(int index, Color textColor) {
    final item = _items[index];

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: TextFormField(
              key: ValueKey('name_$index'),
              initialValue: _text(item['name']),
              style: TextStyle(
                fontSize: 13,
                color: textColor,
              ),
              decoration: InputDecoration(
                hintText: t('Item name'),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (value) {
                item['name'] = value;
              },
            ),
          ),
          SizedBox(
            width: 42,
            child: TextFormField(
              key: ValueKey('qty_$index'),
              initialValue: _text(item['qty']),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: textColor,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (value) {
                item['qty'] = value;
                setState(() {});
              },
            ),
          ),
          SizedBox(
            width: 75,
            child: TextFormField(
              key: ValueKey('price_$index'),
              initialValue: _text(item['price']),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13,
                color: textColor,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (value) {
                item['price'] = value;
                setState(() {});
              },
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(
              minWidth: 28,
              minHeight: 28,
            ),
            onPressed: () => _removeItem(index),
            icon: const Icon(
              Icons.close,
              size: 15,
              color: Colors.redAccent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(
    String title,
    double amount,
    Color textColor, {
    bool isTotal = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          t(title),
          style: TextStyle(
            fontSize: isTotal ? 16 : 14,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.w600,
            color: textColor,
          ),
        ),
        Text(
          _money(amount),
          style: TextStyle(
            fontSize: isTotal ? 17 : 14,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ],
    );
  }

  Widget _buildAmountField(
    String label,
    TextEditingController controller,
    Color textColor,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            t(label),
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
          SizedBox(
            width: 110,
            child: TextFormField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textAlign: TextAlign.end,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(
    Color cardColor,
    Color textColor,
  ) {
    return Column(
      children: [
        _summaryRow('Subtotal', _subtotal, textColor),
        const SizedBox(height: 10),
        _buildAmountField('Tax', _taxController, textColor),
        _buildAmountField('Discount', _discountController, textColor),
        _buildAmountField('Tip', _tipController, textColor),
        const Divider(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 14,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFDCE4FF),
            borderRadius: BorderRadius.circular(14),
          ),
          child: _summaryRow(
            'Total',
            _total,
            const Color(0xFF172044),
            isTotal: true,
          ),
        ),
      ],
    );
  }
  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    final backgroundColor = isDark
        ? const Color(0xFF10131C)
        : const Color(0xFFF5F6FF);

    final cardColor = isDark
        ? const Color(0xFF1C2230)
        : Colors.white;

    final textColor = isDark
        ? Colors.white
        : const Color(0xFF20243A);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        foregroundColor: textColor,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          t('Extracted Result'),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 13,
                  horizontal: 15,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF252F50)
                      : const Color(0xFFE8EDFF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: primaryBlue.withOpacity(0.12),
                  ),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 0),
                    Text(
                      t('Extracted with AI'),
                      style: const TextStyle(
                        color: primaryBlue,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      t('Review the information and save it.'),
                      style: TextStyle(
                        fontSize: 12,
                        color: textColor.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              _buildCard(
                cardColor: cardColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDateField(textColor),
                    const Divider(height: 18),

                    Row(
                      children: [
                        const Icon(
                          Icons.description_outlined,
                          size: 20,
                          color: Colors.grey,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          t('Receipt ID'),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _text(widget.receiptData['receipt_id']).isNotEmpty
                                ? _text(widget.receiptData['receipt_id'])
                                : t('Not saved yet'),
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 13,
                              color: textColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const Divider(height: 18),

                    Row(
                      children: [
                        const Icon(
                          Icons.shopping_bag_outlined,
                          size: 20,
                          color: Colors.grey,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          t('Items'),
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: _addItem,
                          icon: const Icon(Icons.add, size: 17),
                          label: Text(
                            t('Add'),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    ...List.generate(
                      _items.length,
                      (index) => _buildItemRow(index, textColor),
                    ),

                    const Divider(height: 20),

                    _buildSummary(cardColor, textColor),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveReceipt,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: _isSaving
                      ? const CircularProgressIndicator(
                          color: Colors.white,
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.check_circle, size: 19),
                            const SizedBox(width: 8),
                            Text(
                              t('Save Receipt'),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: _isSaving
                      ? null
                      : () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: const Color(0xFFE8ECFF),
                    foregroundColor: primaryBlue,
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: Text(
                    t('Cancel'),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
