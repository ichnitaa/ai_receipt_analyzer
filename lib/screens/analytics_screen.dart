import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../l10n/strings.dart';
import '../services/auth_service.dart';
import '../services/receipt_api_service.dart';

class AnalyticsScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const AnalyticsScreen({
    super.key,
    this.onBack,
  });

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

enum _Period { thisMonth, lastMonth, thisYear, thisWeek }

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  _Period period = _Period.thisMonth;

  late Future<List<Map<String, dynamic>>> _receiptsFuture;

  static const _blue = Color(0xFF2563EB);

  bool get _isDark =>
      Theme.of(context).brightness == Brightness.dark;

  Color get _ink =>
      _isDark ? Colors.white : const Color(0xFF111827);

  Color get _grey =>
      _isDark ? Colors.white60 : const Color(0xFF6B7280);

  Color get _card =>
      _isDark ? const Color(0xFF1B2133) : Colors.white;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr',
    'May', 'Jun', 'Jul', 'Aug',
    'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static const _palette = [
    Color(0xFF2563EB),
    Color(0xFFA855F7),
    Color(0xFF65A30D),
    Color(0xFFF97316),
  ];

  @override
  void initState() {
    super.initState();

    _receiptsFuture = _loadReceipts();

    lang.addListener(_onLanguageChanged);
    AuthService.instance.changes.addListener(_onDataChanged);
    ReceiptApiService.instance.changes.addListener(_onDataChanged);
  }

  void _onLanguageChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    lang.removeListener(_onLanguageChanged);
    AuthService.instance.changes.removeListener(_onDataChanged);
    ReceiptApiService.instance.changes.removeListener(_onDataChanged);

    super.dispose();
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

  Future<void> _refreshReceipts() async {
    final future = _loadReceipts();

    setState(() {
      _receiptsFuture = future;
    });

    try {
      await future;
    } catch (_) {}
  }

  void _handleBack() {
    if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.maybePop(context);
    }
  }

  double _number(dynamic value) {
    if (value is num) return value.toDouble();

    return double.tryParse('$value') ?? 0.0;
  }

  DateTime _receiptDate(Map<String, dynamic> receipt) {
    final raw =
        (receipt['receipt_date'] ?? receipt['created_at'] ?? '')
            .toString()
            .trim();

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

    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  String _merchant(Map<String, dynamic> receipt) {
    final name =
        (receipt['merchant_name'] ??
                receipt['merchant'] ??
                'Unknown Merchant')
            .toString()
            .trim();

    return name.isEmpty ? t('Unknown Merchant') : name;
  }

  double _total(Map<String, dynamic> receipt) {
    return _number(
      receipt['total_amount'] ?? receipt['total'] ?? 0,
    );
  }

  String _periodLabel(_Period value) {
    switch (value) {
      case _Period.thisMonth:
        return t('This Month');
      case _Period.lastMonth:
        return t('Last Month');
      case _Period.thisYear:
        return t('This Year');
      case _Period.thisWeek:
        return t('This Week');
    }
  }

  bool _inPeriod(DateTime date) {
    final now = DateTime.now();

    switch (period) {
      case _Period.thisMonth:
        return date.year == now.year && date.month == now.month;

      case _Period.lastMonth:
        final lastMonth = DateTime(now.year, now.month - 1);

        return date.year == lastMonth.year &&
            date.month == lastMonth.month;

      case _Period.thisYear:
        return date.year == now.year;

      case _Period.thisWeek:
       
        final today = DateTime(now.year, now.month, now.day);
        final weekStart =
            today.subtract(Duration(days: today.weekday - 1));
        final weekEnd = weekStart.add(const Duration(days: 7));
        final day = DateTime(date.year, date.month, date.day);

        return !day.isBefore(weekStart) && day.isBefore(weekEnd);
    }
  }

  List<(String, double)> _last7Months(
    List<Map<String, dynamic>> receipts,
  ) {
    final now = DateTime.now();

    return List.generate(7, (index) {
      final month = DateTime(
        now.year,
        now.month - (6 - index),
      );

      final sum = receipts.where((receipt) {
        final date = _receiptDate(receipt);

        return date.year == month.year &&
            date.month == month.month;
      }).fold<double>(
        0.0,
        (previous, receipt) => previous + _total(receipt),
      );

      return (_months[month.month - 1], sum);
    });
  }

  Map<String, double> _spendingByMerchant(
    List<Map<String, dynamic>> receipts,
  ) {
    final result = <String, double>{};

    for (final receipt in receipts) {
      final merchant = _merchant(receipt);

      result[merchant] =
          (result[merchant] ?? 0.0) + _total(receipt);
    }

    return result;
  }

  Widget _statCard(
    String label,
    String value,
    Color background,
    Color foreground,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t(label),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _barChart(List<(String, double)> data) {
    final highest = data.fold<double>(
      0.0,
      (previous, item) =>
          item.$2 > previous ? item.$2 : previous,
    );

    final maximum = highest <= 0
        ? 200.0
        : math.max(50.0, (highest / 50).ceil() * 50.0)
            .toDouble();

    const chartHeight = 130.0;

    final ticks = [
      maximum,
      maximum * 0.75,
      maximum * 0.5,
      maximum * 0.25,
      0.0,
    ];

    return Column(
      children: [
        SizedBox(
          height: chartHeight + 4,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SizedBox(
                width: 40,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: ticks.map((value) {
                    return Text(
                      value.round().toString(),
                      style: TextStyle(
                        fontSize: 10,
                        color: _ink,
                      ),
                    );
                  }).toList(),
                ),
              ),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: data.map((item) {
                    final barHeight = item.$2 <= 0
                        ? 0.0
                        : math.max(
                            4.0,
                            chartHeight * item.$2 / maximum,
                          ).toDouble();

                    return Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          width: 22,
                          height: barHeight,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(5),
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xFF3B82F6),
                                Color(0xFF1D4ED8),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const SizedBox(width: 40),
            ...data.map(
              (item) => Expanded(
                child: Center(
                  child: Text(
                    t(item.$1),
                    style: TextStyle(
                      fontSize: 11,
                      color: _grey,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _donutChart(
    Map<String, double> spending,
    double total,
  ) {
    final sorted = spending.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topMerchants = sorted.take(3).toList();

    final otherTotal = sorted.skip(3).fold<double>(
          0.0,
          (sum, item) => sum + item.value,
        );

    final items = <MapEntry<String, double>>[
      ...topMerchants,
      if (otherTotal > 0)
        MapEntry(t('Others'), otherTotal),
    ];

    if (total <= 0 || items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            t('No receipts'),
            style: TextStyle(color: _grey),
          ),
        ),
      );
    }

    return Row(
      children: [
        SizedBox(
          width: 130,
          height: 130,
          child: CustomPaint(
            painter: _DonutPainter(
              items.map((item) => item.value).toList(),
              _palette,
              total,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    t('TOTAL'),
                    style: TextStyle(
                      fontSize: 10,
                      color: _grey,
                    ),
                  ),
                  Text(
                    '\$${total.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            children: List.generate(items.length, (index) {
              final item = items[index];
              final percentage =
                  (100 * item.value / total).round();

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: _palette[index % _palette.length],
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.key,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: _ink,
                        ),
                      ),
                    ),
                    Text(
                      '$percentage%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      t(title),
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: _ink,
      ),
    );
  }

  Widget _buildContent(
    List<Map<String, dynamic>> allReceipts,
  ) {
    final filtered = allReceipts
        .where((receipt) => _inPeriod(_receiptDate(receipt)))
        .toList();

    final total = filtered.fold<double>(
      0.0,
      (sum, receipt) => sum + _total(receipt),
    );

    final merchantSpending = _spendingByMerchant(filtered);
    final monthlySpending = _last7Months(allReceipts);

    return RefreshIndicator(
      onRefresh: _refreshReceipts,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Row(
            children: [
              IconButton(
                tooltip: t('Back to Home'),
                icon: Icon(
                  Icons.chevron_left,
                  color: _ink,
                ),
                onPressed: _handleBack,
              ),
              Expanded(
                child: Text(
                  t('Analytics'),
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
                onPressed: _refreshReceipts,
                icon: Icon(
                  Icons.refresh,
                  color: _ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          PopupMenuButton<_Period>(
            onSelected: (value) {
              setState(() => period = value);
            },
            itemBuilder: (_) => _Period.values
                .map(
                  (value) => PopupMenuItem<_Period>(
                    value: value,
                    child: Text(_periodLabel(value)),
                  ),
                )
                .toList(),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(
                      _isDark ? 0.25 : 0.05,
                    ),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _periodLabel(period),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.keyboard_arrow_down,
                    size: 20,
                    color: _ink,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _statCard(
                'Total Spending',
                '\$${total.toStringAsFixed(2)}',
                _isDark
                    ? const Color(0xFF1E2A4A)
                    : const Color(0xFFDCEBFB),
                _isDark
                    ? const Color(0xFF8FA8FF)
                    : _blue,
              ),
              const SizedBox(width: 12),
              _statCard(
                'Receipts',
                '${filtered.length}',
                _isDark
                    ? const Color(0xFF2A1F45)
                    : const Color(0xFFF1E4FB),
                _isDark
                    ? const Color(0xFFB794F6)
                    : const Color(0xFF7C3AED),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _sectionTitle('Monthly Spending'),
          const SizedBox(height: 14),
          _barChart(monthlySpending),
          const SizedBox(height: 26),
          _sectionTitle('Spending by Merchant'),
          const SizedBox(height: 14),
          _donutChart(merchantSpending, total),
          if (filtered.isEmpty) ...[
            const SizedBox(height: 18),
            Center(
              child: Text(
                t('No receipts in this period'),
                style: TextStyle(color: _grey),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _receiptsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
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
                    '${t('Could not load analytics')}\n${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _ink),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _refreshReceipts,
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

        return _buildContent(receipts);
      },
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  final double total;

  _DonutPainter(this.values, this.colors, this.total);

  @override
  void paint(Canvas canvas, Size size) {
    if (total <= 0 || values.isEmpty) return;

    const stroke = 24.0;

    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);

    var start = -math.pi / 2;

    for (var i = 0; i < values.length; i++) {
      final sweep = 2 * math.pi * values[i] / total;

      final paint = Paint()
        ..color = colors[i % colors.length]
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(
        arcRect,
        start,
        math.max(0.0, sweep - 0.02),
        false,
        paint,
      );

      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.total != total ||
        oldDelegate.values.toString() != values.toString();
  }
}
