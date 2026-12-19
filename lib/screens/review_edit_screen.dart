
import 'package:flutter/material.dart';
import '../l10n/strings.dart';

const Color reviewBlue = Color(0xFF3154EE);

class ReviewReceiptItem {
  String name;
  int quantity;
  double price;

  ReviewReceiptItem(this.name, this.quantity, this.price);

  double get total => quantity * price;
}

class ReviewEditScreen extends StatefulWidget {
  final Map<String, dynamic>? receiptData;

  const ReviewEditScreen({
    super.key,
    this.receiptData,
  });

  @override
  State<ReviewEditScreen> createState() =>
      _ReviewEditScreenState();
}

class _ReviewEditScreenState extends State<ReviewEditScreen> {
  late final TextEditingController merchantController;
  late final TextEditingController dateController;

  late final List<ReviewReceiptItem> items;

  @override
  void initState() {
    super.initState();

    final data = widget.receiptData ?? {};

    merchantController = TextEditingController(
      text: (data['merchant_name'] ??
              data['merchant'] ??
              'ABC Supermarket')
          .toString(),
    );

    dateController = TextEditingController(
      text: (data['receipt_date'] ??
              data['date'] ??
              '2026-09-20 14:32')
          .toString(),
    );

    final rawItems = data['items'];

    if (rawItems is List && rawItems.isNotEmpty) {
      items = rawItems.map((item) {
        final map = item is Map
            ? item
            : <String, dynamic>{};

        return ReviewReceiptItem(
          (map['item_name'] ?? map['name'] ?? '').toString(),
          int.tryParse(
                (map['quantity'] ?? map['qty'] ?? 1).toString(),
              ) ??
              1,
          double.tryParse(
                (map['unit_price'] ?? map['price'] ?? 0).toString(),
              ) ??
              0.0,
        );
      }).toList();
    } else {
      items = [
        ReviewReceiptItem('Coca Cola', 2, 1.50),
        ReviewReceiptItem('Bread', 1, 2.00),
        ReviewReceiptItem('Milk', 1, 1.80),
        ReviewReceiptItem('Eggs', 1, 2.50),
      ];
    }

    lang.addListener(_onLanguageChanged);
  }

  @override
  void dispose() {
    lang.removeListener(_onLanguageChanged);

    merchantController.dispose();
    dateController.dispose();

    super.dispose();
  }

  void _onLanguageChanged() {
    if (!mounted) return;
    setState(() {});
  }

  double get subtotal =>
      items.fold(0.0, (sum, item) => sum + item.total);

  double get tax => subtotal * 0.07;

  double get total => subtotal + tax;

  String _money(double amount) =>
      '\$${amount.toStringAsFixed(2)}';

  Future<void> editItem(int index) async {
    final item = items[index];

    final nameController =
        TextEditingController(text: item.name);

    final quantityController =
        TextEditingController(text: '${item.quantity}');

    final priceController = TextEditingController(
      text: item.price.toStringAsFixed(2),
    );

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(t('Edit Item')),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: t('Item Name'),
                      prefixIcon: const Icon(
                        Icons.inventory_2_outlined,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  TextField(
                    controller: quantityController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: t('Quantity'),
                      prefixIcon: const Icon(Icons.numbers),
                    ),
                  ),

                  const SizedBox(height: 12),

                  TextField(
                    controller: priceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: t('Unit Price'),
                      prefixIcon: const Icon(Icons.attach_money),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: Text(t('Cancel')),
              ),

              ElevatedButton(
                onPressed: () {
                  final name = nameController.text.trim();

                  final quantity = int.tryParse(
                    quantityController.text.trim(),
                  );

                  final price = double.tryParse(
                    priceController.text.trim(),
                  );

                  if (name.isEmpty ||
                      quantity == null ||
                      quantity < 1 ||
                      price == null ||
                      !price.isFinite ||
                      price < 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          t('Please enter valid item details.'),
                        ),
                      ),
                    );
                    return;
                  }

                  setState(() {
                    item.name = name;
                    item.quantity = quantity;
                    item.price = price;
                  });

                  Navigator.pop(dialogContext);
                },
                child: Text(t('Update')),
              ),
            ],
          );
        },
      );
    } finally {
      nameController.dispose();
      quantityController.dispose();
      priceController.dispose();
    }
  }

  Future<void> editDate() async {
    final datePart = dateController.text.split(' ').first;

    final initialDate =
        DateTime.tryParse(datePart) ?? DateTime.now();

    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: t('Select receipt date'),
      cancelText: t('Cancel'),
      confirmText: t('OK'),
    );

    if (selected == null || !mounted) return;

    final timeParts = dateController.text.split(' ');

    final time = timeParts.length > 1
        ? timeParts[1]
        : '14:32';

    setState(() {
      dateController.text =
          '${selected.year}-'
          '${selected.month.toString().padLeft(2, '0')}-'
          '${selected.day.toString().padLeft(2, '0')} '
          '$time';
    });
  }

  void _deleteItem(int index) {
    setState(() {
      items.removeAt(index);
    });
  }

  void saveReceipt() {
    if (merchantController.text.trim().isEmpty ||
        items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            items.isEmpty
                ? t('Please add at least one item.')
                : t('Enter a merchant and at least one item.'),
          ),
        ),
      );
      return;
    }

    final receiptData = <String, dynamic>{
      'merchant': merchantController.text.trim(),
      'merchant_name': merchantController.text.trim(),
      'date': dateController.text,
      'receipt_date': dateController.text,
      'items': items.map((item) {
        return <String, dynamic>{
          'name': item.name,
          'item_name': item.name,
          'quantity': item.quantity,
          'price': item.price,
          'unit_price': item.price,
          'total': item.total,
        };
      }).toList(),
      'subtotal': subtotal,
      'tax': tax,
      'total': total,
    };

    Navigator.pop(context, receiptData);
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    final backgroundColor = isDark
        ? const Color(0xFF10131C)
        : const Color(0xFFFAFAFE);

    final cardColor = isDark
        ? const Color(0xFF1C2230)
        : Colors.white;

    final textColor = isDark
        ? Colors.white
        : const Color(0xFF171938);

    final secondaryTextColor =
        isDark ? Colors.white60 : Colors.black54;

    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        backgroundColor: isDark
            ? const Color(0xFF10131C)
            : Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: textColor,
          ),
        ),
        title: Text(
          t('Review & Edit'),
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ),

      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 25),
          children: [
            
            _sectionTitle('Merchant', textColor),

            const SizedBox(height: 8),

            TextField(
              controller: merchantController,
              style: TextStyle(color: textColor),
              decoration: inputDecoration(
                hint: t('Enter merchant name'),
                suffix: const Icon(
                  Icons.edit,
                  color: reviewBlue,
                ),
                cardColor: cardColor,
              ),
            ),

            const SizedBox(height: 20),
            _sectionTitle('Date', textColor),

            const SizedBox(height: 8),

            TextField(
              controller: dateController,
              readOnly: true,
              onTap: editDate,
              style: TextStyle(color: textColor),
              decoration: inputDecoration(
                hint: t('Select receipt date'),
                suffix: const Icon(
                  Icons.calendar_month,
                  color: reviewBlue,
                ),
                cardColor: cardColor,
              ),
            ),

            const SizedBox(height: 28),

            
            Row(
              children: [
                Expanded(
                  child: Text(
                    t('Items'),
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                ),
                Text(
                  '${items.length} ${t('items')}',
                  style: TextStyle(
                    fontSize: 13,
                    color: secondaryTextColor,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            
            ...List.generate(items.length, (index) {
              final item = items[index];

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: isDark
                        ? Colors.white10
                        : const Color(0xFFEDEFF6),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: textColor,
                            ),
                          ),

                          const SizedBox(height: 5),

                          Text(
                            '${t('Qty')}: ${item.quantity}',
                            style: TextStyle(
                              fontSize: 12,
                              color: secondaryTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),

                    Expanded(
                      flex: 2,
                      child: Text(
                        _money(item.total),
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                    ),

                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: t('Edit item'),
                      onPressed: () => editItem(index),
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 19,
                        color: reviewBlue,
                      ),
                    ),

                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: t('Delete item'),
                      onPressed: () => _deleteItem(index),
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 21,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              );
            }),

            const Divider(height: 25),

           
            summaryRow(
              'Subtotal',
              subtotal,
              textColor,
            ),

            const SizedBox(height: 14),

            summaryRow(
              'Tax (7%)',
              tax,
              textColor,
            ),

            const SizedBox(height: 15),

          
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF26365F)
                    : const Color(0xFFEAF0FF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      t('Total'),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Text(
                    _money(total),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            
            SizedBox(
              height: 56,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF4776F5),
                      Color(0xFF263FEA),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: FilledButton(
                  onPressed: saveReceipt,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(17),
                    ),
                  ),
                  child: Text(
                    t('Save Receipt'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 8),

            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                t('Cancel'),
                style: const TextStyle(
                  color: reviewBlue,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String label, Color textColor) {
    return Text(
      t(label),
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: textColor,
      ),
    );
  }

  InputDecoration inputDecoration({
    String? hint,
    Widget? suffix,
    required Color cardColor,
  }) {
    return InputDecoration(
      hintText: hint,
      suffixIcon: suffix,
      filled: true,
      fillColor: cardColor,
      contentPadding: const EdgeInsets.all(17),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Color(0xFFEDEFF6),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: reviewBlue,
        ),
      ),
    );
  }

  Widget summaryRow(
    String label,
    double amount,
    Color textColor,
  ) {
    return Row(
      children: [
        Expanded(
          child: Text(
            t(label),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ),
        Text(
          _money(amount),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ],
    );
  }
}
