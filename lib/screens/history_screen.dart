
import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/auth_service.dart';
import '../services/receipt_api_service.dart';

class HistoryScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const HistoryScreen({
    super.key,
    this.onBack,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

enum _Range { all, thisMonth, lastMonth }

class _HistoryScreenState extends State<HistoryScreen> {
  String q = '';
  _Range range = _Range.all;

  static const _blue = Color(0xFF2563EB);

  bool get _isDark =>
      Theme.of(context).brightness == Brightness.dark;

  Color get _ink =>
      _isDark ? Colors.white : const Color(0xFF111827);

  Color get _grey =>
      _isDark ? Colors.white60 : const Color(0xFF6B7280);

  Color get _fieldBg =>
      _isDark ? const Color(0xFF1E2744) : const Color(0xFFE8EEFB);

  Color get _card =>
      _isDark ? const Color(0xFF1B2133) : Colors.white;

  Color get _sheetBg =>
      _isDark ? const Color(0xFF111522) : const Color(0xFFF8F9FD);

  Color get _chipBorder =>
      _isDark ? const Color(0xFF2A3350) : const Color(0xFFE5E7EB);

  Color get _accentText =>
      _isDark ? const Color(0xFF8FA8FF) : _blue;

  late Future<List<Map<String, dynamic>>> _receiptsFuture;

  @override
  void initState() {
    super.initState();

    _receiptsFuture = _loadReceipts();

    lang.addListener(_onLanguageChanged);
    AuthService.instance.changes.addListener(_onDataChanged);
    ReceiptApiService.instance.changes.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    lang.removeListener(_onLanguageChanged);
    AuthService.instance.changes.removeListener(_onDataChanged);
    ReceiptApiService.instance.changes.removeListener(_onDataChanged);

    super.dispose();
  }

  void _onLanguageChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _handleBack() {
    if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.maybePop(context);
    }
  }

  void _onDataChanged() {
    if (!mounted) return;

    setState(() {
      _receiptsFuture = _loadReceipts();
    });
  }

  Future<List<Map<String, dynamic>>> _loadReceipts() {
    return ReceiptApiService.instance.getReceipts();
  }

  Future<void> _refresh() async {
    final future = _loadReceipts();

    setState(() {
      _receiptsFuture = future;
    });

    try {
      await future;
    } catch (_) {}
  }

  DateTime? _parseDate(Map<String, dynamic> receipt) {
    final raw =
        (receipt['receipt_date'] ?? receipt['created_at'] ?? '')
            .toString()
            .trim();

    if (raw.isEmpty || raw == 'null') return null;

    final parsed = DateTime.tryParse(raw);

    if (parsed != null) return parsed;

    final parts = raw.split(RegExp(r'[/\-.]'));

    if (parts.length == 3) {
      final first = int.tryParse(parts[0]);
      final second = int.tryParse(parts[1]);
      final third = int.tryParse(parts[2]);

      if (first != null && second != null && third != null) {
        if (parts[0].length == 4) {
          return DateTime(first, second, third);
        }

        return DateTime(third, second, first);
      }
    }

    return null;
  }

  String _merchant(Map<String, dynamic> receipt) {
    final merchant =
        (receipt['merchant_name'] ??
                receipt['merchant'] ??
                'Unknown Merchant')
            .toString()
            .trim();

    return merchant.isEmpty ? t('Unknown Merchant') : merchant;
  }

  double _total(Map<String, dynamic> receipt) {
    final value =
        receipt['total_amount'] ?? receipt['total'] ?? 0;

    if (value is num) return value.toDouble();

    return double.tryParse(value.toString()) ?? 0.0;
  }

  String _formatDate(DateTime? date) {
    if (date == null) return t('Unknown date');

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return '${t(months[date.month - 1])} ${date.day}, ${date.year}';
  }

  bool _inRange(DateTime? date) {
    if (range == _Range.all) return true;
    if (date == null) return false;

    final now = DateTime.now();

    switch (range) {
      case _Range.all:
        return true;

      case _Range.thisMonth:
        return date.year == now.year &&
            date.month == now.month;

      case _Range.lastMonth:
        final last = DateTime(now.year, now.month - 1);

        return date.year == last.year &&
            date.month == last.month;
    }
  }

  (IconData, Color) _style(String merchant) {
    final name = merchant.toLowerCase();

    if (name.contains('market') ||
        name.contains('mart') ||
        name.contains('shop')) {
      return (Icons.shopping_cart, const Color(0xFFEF4444));
    }

    if (name.contains('coffee') ||
        name.contains('cafe') ||
        name.contains('restaurant')) {
      return (
        Icons.local_cafe,
        _isDark
            ? const Color(0xFF7540E8)
            : const Color(0xFF111827),
      );
    }

    if (name.contains('bank')) {
      return (Icons.account_balance, const Color(0xFF10B981));
    }

    if (name.contains('target') || name.contains('store')) {
      return (Icons.storefront, const Color(0xFFEF4444));
    }

    return (Icons.receipt_long, _blue);
  }

  Widget _chip(String label, _Range value) {
    final selected = range == value;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () {
          setState(() => range = value);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            color: selected ? _blue : _card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? _blue : _chipBorder,
            ),
          ),
          child: Text(
            t(label),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : _ink,
            ),
          ),
        ),
      ),
    );
  }

  bool _matchesSearch(Map<String, dynamic> receipt) {
    if (q.trim().isEmpty) return true;

    final query = q.toLowerCase().trim();
    final merchant = _merchant(receipt).toLowerCase();

    if (merchant.contains(query)) return true;

    final items = receipt['items'];

    if (items is List) {
      for (final item in items) {
        if (item is Map) {
          final name =
              (item['item_name'] ?? item['name'] ?? '')
                  .toString()
                  .toLowerCase();

          if (name.contains(query)) return true;
        }
      }
    }

    return false;
  }

  void _showDetails(Map<String, dynamic> receipt) {
    final merchant = _merchant(receipt);
    final date = _formatDate(_parseDate(receipt));
    final total = _total(receipt);
    final notes = (receipt['notes'] ?? '').toString();
    final items = receipt['items'];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          constraints: BoxConstraints(
            maxHeight:
                MediaQuery.of(sheetContext).size.height * 0.8,
          ),
          decoration: BoxDecoration(
            color: _sheetBg,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(24),
            ),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      height: 4,
                      width: 42,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          t('Receipt Details'),
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: _ink,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            Navigator.pop(sheetContext),
                        icon: Icon(Icons.close, color: _ink),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _card,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          merchant,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: _ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(date, style: TextStyle(color: _grey)),
                        const Divider(height: 28),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                t('Total'),
                                style: TextStyle(color: _ink),
                              ),
                            ),
                            Text(
                              '\$${total.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 20,
                                color: _accentText,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  Text(
                    t('Items'),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: _ink,
                    ),
                  ),

                  const SizedBox(height: 10),

                  if (items is List && items.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _card,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: items.map<Widget>((item) {
                          if (item is! Map) {
                            return const SizedBox.shrink();
                          }

                          final name =
                              (item['item_name'] ??
                                      item['name'] ??
                                      'Item')
                                  .toString();

                          final quantity = item['quantity'] ?? 1;

                          final price = item['unit_price'] ??
                              item['price'] ??
                              item['line_total'] ??
                              0;

                          final amount = price is num
                              ? price.toDouble()
                              : double.tryParse('$price') ?? 0.0;

                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: _ink),
                                  ),
                                ),
                                Text(
                                  '× $quantity',
                                  style: TextStyle(color: _grey),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '\$${amount.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: _ink,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    )
                  else
                    Text(
                      t('No receipt items available'),
                      style: TextStyle(color: _grey),
                    ),

                  if (notes.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(
                      t('Notes'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(notes, style: TextStyle(color: _ink)),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _tile(Map<String, dynamic> receipt) {
    final merchant = _merchant(receipt);
    final total = _total(receipt);
    final date = _formatDate(_parseDate(receipt));
    final (icon, color) = _style(merchant);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(_isDark ? 0.25 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 6,
        ),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
        title: Text(
          merchant,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            color: _ink,
          ),
        ),
        subtitle: Text(
          '\$${total.toStringAsFixed(2)}  ·  $date',
          style: TextStyle(fontSize: 12.5, color: _grey),
        ),
        trailing: Icon(Icons.chevron_right, color: _grey),
        onTap: () => _showDetails(receipt),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.receipt_long_outlined,
              size: 54,
              color: Colors.grey,
            ),
            const SizedBox(height: 12),
            Text(
              t('No receipts'),
              style: TextStyle(
                fontSize: 16,
                color: _grey,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: t('Back to Home'),
                icon: Icon(
                  Icons.chevron_left,
                  color: _grey,
                ),
                onPressed: _handleBack,
              ),
              Expanded(
                child: Text(
                  t('Receipt History'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
              ),
              IconButton(
                tooltip: t('Refresh'),
                onPressed: _refresh,
                icon: Icon(Icons.refresh, color: _ink),
              ),
            ],
          ),

          const SizedBox(height: 12),

          TextField(
            style: TextStyle(color: _ink),
            decoration: InputDecoration(
              prefixIcon: Icon(Icons.search, color: _ink),
              hintText: t('Search receipts...'),
              hintStyle: TextStyle(color: _grey),
              filled: true,
              fillColor: _fieldBg,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (value) {
              setState(() => q = value);
            },
          ),

          const SizedBox(height: 14),

          Align(
            alignment: Alignment.centerLeft,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _chip('All', _Range.all),
                  _chip('This Month', _Range.thisMonth),
                  _chip('Last Month', _Range.lastMonth),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _receiptsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                        ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.cloud_off_outlined,
                            size: 48,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${t('Could not load receipts')}\n${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: _ink),
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: _refresh,
                            icon: const Icon(Icons.refresh),
                            label: Text(t('Retry')),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final receipts =
                    snapshot.data ?? <Map<String, dynamic>>[];

                final filtered = receipts.where((receipt) {
                  return _matchesSearch(receipt) &&
                      _inRange(_parseDate(receipt));
                }).toList();

                filtered.sort((a, b) {
                  final dateA = _parseDate(a) ??
                      DateTime.fromMillisecondsSinceEpoch(0);

                  final dateB = _parseDate(b) ??
                      DateTime.fromMillisecondsSinceEpoch(0);

                  return dateB.compareTo(dateA);
                });

                if (filtered.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView(
                      physics:
                          const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: 300,
                          child: _emptyState(),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.builder(
                    physics:
                        const AlwaysScrollableScrollPhysics(),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      return _tile(filtered[index]);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
