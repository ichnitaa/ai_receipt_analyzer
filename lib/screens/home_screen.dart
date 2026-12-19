
import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/auth_service.dart';
import '../services/receipt_api_service.dart';

const Color blue = Color(0xFF2860F5);
const Color purple = Color(0xFF7540E8);
const Color pageBg = Color(0xFFF8F9FD);

Widget statCard(
  BuildContext context,
  String label,
  String value,
  Color color,
) {
  final isDark =
      Theme.of(context).brightness == Brightness.dark;

  return Expanded(
    child: Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1B2133)
            : color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            height: 43,
            width: 43,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.receipt_long,
              color: Colors.white,
              size: 23,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t(label),
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? Colors.white70
                        : Colors.black54,
                  ),
                ),
                const SizedBox(height: 5),
                FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? Colors.white
                          : const Color(0xFF171938),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class HomeScreen extends StatefulWidget {
  final VoidCallback onScan;
  final VoidCallback onHistory;

  const HomeScreen({
    super.key,
    required this.onScan,
    required this.onHistory,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Map<String, dynamic>>> _receiptsFuture;

  bool get _isDark =>
      Theme.of(context).brightness == Brightness.dark;

  Color get _pageBackground =>
      _isDark ? const Color(0xFF101522) : pageBg;

  Color get _cardBackground =>
      _isDark ? const Color(0xFF1B2133) : Colors.white;

  Color get _textColor =>
      _isDark ? Colors.white : const Color(0xFF171938);

  Color get _secondaryTextColor =>
      _isDark ? Colors.white70 : Colors.black54;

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

  double _number(dynamic value) {
    if (value is num) return value.toDouble();

    return double.tryParse('$value') ?? 0.0;
  }

  String _merchant(Map<String, dynamic> receipt) {
    final name = (
      receipt['merchant_name'] ??
      receipt['merchant'] ??
      ''
    ).toString().trim();

    return name.isEmpty ? t('Unknown Merchant') : name;
  }

  double _total(Map<String, dynamic> receipt) {
    return _number(
      receipt['total_amount'] ?? receipt['total'] ?? 0,
    );
  }

  DateTime? _date(Map<String, dynamic> receipt) {
    final value = (
      receipt['receipt_date'] ??
      receipt['date'] ??
      receipt['created_at'] ??
      ''
    ).toString().trim();

    if (value.isEmpty || value == 'null') return null;

    final parsed = DateTime.tryParse(value);

    if (parsed != null) return parsed;

    final parts = value.split(RegExp(r'[/\-.]'));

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

  String _formatDate(DateTime? date) {
    if (date == null) return t('Unknown date');

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return '${t(months[date.month - 1])} ${date.day}, ${date.year}';
  }

  double _monthTotal(List<Map<String, dynamic>> receipts) {
    final now = DateTime.now();

    return receipts.where((receipt) {
      final date = _date(receipt);

      return date != null &&
          date.year == now.year &&
          date.month == now.month;
    }).fold<double>(
      0.0,
      (sum, receipt) => sum + _total(receipt),
    );
  }

  (IconData, Color) _merchantStyle(String merchant) {
    final name = merchant.toLowerCase();

    if (name.contains('market') ||
        name.contains('mart') ||
        name.contains('shop')) {
      return (Icons.shopping_cart, const Color(0xFFEF4444));
    }

    if (name.contains('coffee') ||
        name.contains('cafe') ||
        name.contains('restaurant')) {
      return (Icons.local_cafe, purple);
    }

    if (name.contains('bank')) {
      return (Icons.account_balance, const Color(0xFF10B981));
    }

    return (Icons.receipt_long, blue);
  }

  void _showReceiptDetails(Map<String, dynamic> receipt) {
    final merchant = _merchant(receipt);
    final total = _total(receipt);
    final date = _formatDate(_date(receipt));

    final address = (
      receipt['merchant_address'] ??
      receipt['address'] ??
      ''
    ).toString();

    final notes = (receipt['notes'] ?? '').toString();
    final rawItems = receipt['items'];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final dark =
            Theme.of(sheetContext).brightness == Brightness.dark;

        final sheetBg =
            dark ? const Color(0xFF101522) : pageBg;

        final cardBg =
            dark ? const Color(0xFF1B2133) : Colors.white;

        final textColor =
            dark ? Colors.white : const Color(0xFF171938);

        final secondaryColor =
            dark ? Colors.white70 : Colors.black54;

        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.8,
          ),
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(24),
            ),
          ),
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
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
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () =>
                          Navigator.pop(sheetContext),
                      icon: Icon(Icons.close, color: textColor),
                    ),
                  ],
                ),

                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        merchant,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),

                      if (address.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          address,
                          style: TextStyle(color: secondaryColor),
                        ),
                      ],

                      const SizedBox(height: 5),

                      Text(
                        date,
                        style: TextStyle(color: secondaryColor),
                      ),

                      Divider(
                        height: 28,
                        color: secondaryColor.withOpacity(0.3),
                      ),

                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              t('Total Spending'),
                              style: TextStyle(color: textColor),
                            ),
                          ),
                          Text(
                            '\$${total.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: blue,
                              fontSize: 21,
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
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),

                const SizedBox(height: 10),

                if (rawItems is List && rawItems.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: rawItems.map<Widget>((item) {
                        if (item is! Map) {
                          return const SizedBox.shrink();
                        }

                        final name = (
                          item['item_name'] ??
                          item['name'] ??
                          'Item'
                        ).toString();

                        final qty = item['quantity'] ?? 1;

                        final price = _number(
                          item['unit_price'] ??
                          item['price'] ??
                          item['line_total'] ??
                          0,
                        );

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
                                  style: TextStyle(color: textColor),
                                ),
                              ),

                              Text(
                                '× $qty',
                                style: TextStyle(color: textColor),
                              ),

                              const SizedBox(width: 12),

                              Text(
                                '\$${price.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: textColor,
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
                    style: TextStyle(color: secondaryColor),
                  ),

                if (notes.isNotEmpty) ...[
                  const SizedBox(height: 18),

                  Text(
                    t('Notes'),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    notes,
                    style: TextStyle(color: textColor),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _receiptTile(Map<String, dynamic> receipt) {
    final merchant = _merchant(receipt);
    final total = _total(receipt);
    final date = _formatDate(_date(receipt));
    final (icon, color) = _merchantStyle(merchant);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _cardBackground,
        borderRadius: BorderRadius.circular(17),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 5,
        ),
        leading: Container(
          height: 46,
          width: 46,
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(
          merchant,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: _textColor,
          ),
        ),
        subtitle: Text(
          '\$${total.toStringAsFixed(2)}  •  $date',
          style: TextStyle(
            color: _secondaryTextColor,
            fontSize: 12,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: _secondaryTextColor,
        ),
        onTap: () => _showReceiptDetails(receipt),
      ),
    );
  }

  Widget _quickAction({
    required String title,
    required IconData icon,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          height: 150,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: colors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: colors.first.withOpacity(0.15),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 43, color: Colors.white),
              const SizedBox(height: 14),
              Text(
                t(title),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDashboard(
    BuildContext context,
    List<Map<String, dynamic>> receipts,
  ) {
    final currentHour = DateTime.now().hour;

    final greeting = currentHour < 12
        ? 'Good Morning'
        : currentHour < 17
            ? 'Good Afternoon'
            : 'Good Evening';

    final total = receipts.fold<double>(
      0.0,
      (sum, receipt) => sum + _total(receipt),
    );

    final monthTotal = _monthTotal(receipts);

    final recent = List<Map<String, dynamic>>.from(receipts)
      ..sort((a, b) {
        final dateA =
            _date(a) ?? DateTime.fromMillisecondsSinceEpoch(0);

        final dateB =
            _date(b) ?? DateTime.fromMillisecondsSinceEpoch(0);

        return dateB.compareTo(dateA);
      });

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 25),
        children: [
          Row(
            children: [
              Expanded(
                child: ValueListenableBuilder<int>(
                  valueListenable: AuthService.instance.changes,
                  builder: (context, _, __) {
                    return FutureBuilder<AppUser?>(
                      future: AuthService.instance.currentUser(),
                      builder: (context, snapshot) {
                        final name =
                            (snapshot.data?.name ?? '').trim();

                        final firstName = name.isEmpty
                            ? t('User')
                            : name.split(RegExp(r'\s+')).first;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${t(greeting)},',
                              style: TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.bold,
                                color: _textColor,
                              ),
                            ),
                            Text(
                              '$firstName! 👋',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.bold,
                                color: _textColor,
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),

              IconButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(t('No new notifications')),
                    ),
                  );
                },
                icon: Icon(
                  Icons.notifications_none_rounded,
                  size: 30,
                  color: _textColor,
                ),
              ),
            ],
          ),

          const SizedBox(height: 25),

          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF42A5F5),
                  Color(0xFF2450F5),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(23),
              boxShadow: [
                BoxShadow(
                  color: blue.withOpacity(0.20),
                  blurRadius: 15,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t('Total Spending'),
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '\$${total.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 29,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: Colors.white,
                  size: 35,
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              statCard(
                context,
                'Receipts',
                '${receipts.length}',
                purple,
              ),
              statCard(
                context,
                'This Month',
                '\$${monthTotal.toStringAsFixed(2)}',
                const Color(0xFFFFA52F),
              ),
            ],
          ),

          const SizedBox(height: 28),

          Text(
            t('Quick Actions'),
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: _textColor,
            ),
          ),

          const SizedBox(height: 15),

          Row(
            children: [
              Expanded(
                child: _quickAction(
                  title: 'Scan Receipt',
                  icon: Icons.camera_alt_outlined,
                  colors: const [
                    Color(0xFF4776F5),
                    Color(0xFF4935DB),
                  ],
                  onTap: widget.onScan,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _quickAction(
                  title: 'Upload Image',
                  icon: Icons.image_outlined,
                  colors: const [
                    Color(0xFF9870F5),
                    Color(0xFF7540E8),
                  ],
                  onTap: widget.onScan,
                ),
              ),
            ],
          ),

          const SizedBox(height: 28),

          Row(
            children: [
              Expanded(
                child: Text(
                  t('Recent Receipts'),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _textColor,
                  ),
                ),
              ),
              TextButton(
                onPressed: widget.onHistory,
                child: Text(
                  t('View All'),
                  style: const TextStyle(
                    color: blue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          if (receipts.isEmpty)
            Container(
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: _cardBackground,
                borderRadius: BorderRadius.circular(17),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 42,
                    color: _secondaryTextColor,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t('No receipts yet'),
                    style: TextStyle(
                      color: _secondaryTextColor,
                    ),
                  ),
                ],
              ),
            )
          else
            ...recent.take(5).map(_receiptTile),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBackground,
      body: SafeArea(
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
                  padding: const EdgeInsets.all(24),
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
                        style: TextStyle(color: _textColor),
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

            final receipts = snapshot.data ??
                <Map<String, dynamic>>[];

            return _buildDashboard(context, receipts);
          },
        ),
      ),
    );
  }
}
