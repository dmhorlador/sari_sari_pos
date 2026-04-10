import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../models/receipt_data.dart';
import '../models/store_settings.dart';
import '../database/database_helper.dart';
import '../services/receipt_service.dart';
import '../services/printer_manager.dart';
import '../theme.dart';
import 'receipt_preview_screen.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  DateTime _selectedDate = DateTime.now();
  DailySummary? _summary;
  List<Sale> _sales = [];
  List<Map<String, dynamic>> _chartData = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    _summary = await DatabaseHelper.instance.getDailySummary(_selectedDate);
    _sales = await DatabaseHelper.instance.getSalesForDate(_selectedDate);
    _chartData = await DatabaseHelper.instance.getLast7DaysSales();
    setState(() => _loading = false);
  }

  void _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
              primary: AppTheme.primary, surface: AppTheme.surface)),
        child: child!,
      ),
    );
    if (date != null) {
      setState(() => _selectedDate = date);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('MMMM d, y');
    final isToday = DateFormat('yyyyMMdd').format(_selectedDate) ==
        DateFormat('yyyyMMdd').format(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sales Summary'),
        actions: [
          TextButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_today_rounded, size: 16),
            label: Text(isToday ? 'Today' : dateFmt.format(_selectedDate)),
            style: TextButton.styleFrom(foregroundColor: AppTheme.accent),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Summary cards
                    _SummaryCard(summary: _summary!),
                    const SizedBox(height: 16),

                    // 7-day chart
                    _WeekChart(data: _chartData),
                    const SizedBox(height: 16),

                    // Top items
                    if (_summary!.topItems.isNotEmpty) ...[
                      Text('Top Items', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      ..._summary!.topItems.map((item) => _TopItemTile(item: item)),
                      const SizedBox(height: 16),
                    ],

                    // Transactions
                    Text('Transactions (${_sales.length})',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    if (_sales.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(32),
                        alignment: Alignment.center,
                        child: Column(children: [
                          const Text('🧾', style: TextStyle(fontSize: 40)),
                          const SizedBox(height: 8),
                          Text('No sales on this day',
                              style: Theme.of(context).textTheme.bodyMedium),
                        ]),
                      )
                    else
                      ..._sales.map((sale) => _SaleTile(sale: sale)),
                  ],
                ),
              ),
            ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final DailySummary summary;
  const _SummaryCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [AppTheme.primary.withOpacity(0.2), AppTheme.primary.withOpacity(0.05)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.primary.withOpacity(0.3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Total Revenue', style: Theme.of(context).textTheme.bodyMedium),
        Text(formatPeso(summary.totalRevenue),
            style: Theme.of(context).textTheme.displayLarge?.copyWith(
                color: AppTheme.textPrimary)),
        const SizedBox(height: 16),
        Row(children: [
          _StatChip(
            icon: '💵', label: 'Cash',
            value: formatPeso(summary.cashTotal),
            color: AppTheme.success,
          ),
          const SizedBox(width: 12),
          _StatChip(
            icon: '📝', label: 'Utang',
            value: formatPeso(summary.creditTotal),
            color: AppTheme.credit,
          ),
          const SizedBox(width: 12),
          _StatChip(
            icon: '🧾', label: 'Txns',
            value: '${summary.transactionCount}',
            color: AppTheme.accent,
          ),
        ]),
      ]),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String icon, label, value;
  final Color color;
  const _StatChip({required this.icon, required this.label,
      required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(icon, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 4),
          Text(label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11)),
          Text(value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: color, fontWeight: FontWeight.w700, fontSize: 14)),
        ]),
      ),
    );
  }
}

class _WeekChart extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  const _WeekChart({required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox.shrink();
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final maxY = data.fold<double>(0, (max, e) => (e['total'] as double) > max
        ? (e['total'] as double) : max) * 1.3;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Last 7 Days', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 16),
        SizedBox(
          height: 140,
          child: BarChart(
            BarChartData(
              maxY: maxY == 0 ? 100 : maxY,
              barGroups: List.generate(data.length, (i) {
                final total = (data[i]['total'] as double);
                return BarChartGroupData(x: i, barRods: [
                  BarChartRodData(
                    toY: total,
                    color: i == data.length - 1 ? AppTheme.primary : AppTheme.primary.withOpacity(0.5),
                    width: 24,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ]);
              }),
              titlesData: FlTitlesData(
                leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (v, _) {
                      final date = data[v.toInt()]['date'] as DateTime;
                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(days[date.weekday - 1],
                            style: const TextStyle(
                                color: AppTheme.textSecondary, fontSize: 11)),
                      );
                    },
                  ),
                ),
              ),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) =>
                    const FlLine(color: AppTheme.border, strokeWidth: 1),
              ),
              borderData: FlBorderData(show: false),
            ),
          ),
        ),
      ]),
    );
  }
}

class _TopItemTile extends StatelessWidget {
  final TopItem item;
  const _TopItemTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(children: [
        const Text('📦', style: TextStyle(fontSize: 16)),
        const SizedBox(width: 10),
        Expanded(child: Text(item.name,
            style: Theme.of(context).textTheme.titleMedium)),
        Text('×${item.qty}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.accent)),
        const SizedBox(width: 12),
        Text(formatPeso(item.revenue),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppTheme.success, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class _SaleTile extends StatefulWidget {
  final Sale sale;
  const _SaleTile({required this.sale});

  @override
  State<_SaleTile> createState() => _SaleTileState();
}

class _SaleTileState extends State<_SaleTile> {
  List<SaleItem>? _items;
  bool _expanded = false;

  void _toggle() async {
    if (_items == null) {
      _items = await DatabaseHelper.instance.getSaleItems(widget.sale.id);
    }
    setState(() => _expanded = !_expanded);
  }

  Future<void> _viewReceipt() async {
    _items ??= await DatabaseHelper.instance.getSaleItems(widget.sale.id);
    final settings = StoreSettings.instance;
    final receipt = ReceiptData(
      sale: widget.sale,
      items: _items!,
      cashReceived: widget.sale.paymentType == 'cash' ? widget.sale.total : 0,
      change: 0,
      storeName: settings.storeName,
      storeAddress: settings.storeAddress,
      storePhone: settings.storePhone,
    );
    if (!mounted) return;
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => ReceiptPreviewScreen(receipt: receipt)));
  }

  Future<void> _quickPrint() async {
    _items ??= await DatabaseHelper.instance.getSaleItems(widget.sale.id);
    final settings = StoreSettings.instance;
    final receipt = ReceiptData(
      sale: widget.sale,
      items: _items!,
      cashReceived: widget.sale.paymentType == 'cash' ? widget.sale.total : 0,
      change: 0,
      storeName: settings.storeName,
      storeAddress: settings.storeAddress,
      storePhone: settings.storePhone,
    );
    final bytes = ReceiptService.instance.buildEscPosBytes(receipt);
    final ok = await PrinterManager.instance.printBytes(bytes);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? '✓ Receipt sent to printer' : 'No printer connected'),
      backgroundColor: ok ? AppTheme.success : AppTheme.warning,
      duration: const Duration(seconds: 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final timeFmt = DateFormat('h:mm a');
    final isCredit = widget.sale.paymentType == 'credit';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(children: [
        ListTile(
          onTap: _toggle,
          leading: Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: isCredit
                  ? AppTheme.credit.withOpacity(0.15)
                  : AppTheme.success.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isCredit ? Icons.credit_card_rounded : Icons.payments_rounded,
              color: isCredit ? AppTheme.credit : AppTheme.success,
              size: 20,
            ),
          ),
          title: Text(timeFmt.format(widget.sale.createdAt),
              style: Theme.of(context).textTheme.titleMedium),
          subtitle: Text(
            isCredit ? 'Credit (Utang)' : 'Cash',
            style: TextStyle(
              color: isCredit ? AppTheme.credit : AppTheme.success,
              fontSize: 12,
            ),
          ),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(formatPeso(widget.sale.total),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700)),
            const SizedBox(width: 4),
            PopupMenuButton(
              color: AppTheme.surface,
              icon: const Icon(Icons.more_vert_rounded,
                  color: AppTheme.textSecondary, size: 18),
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'view',
                  child: Row(children: [
                    Icon(Icons.receipt_long_rounded, size: 16, color: AppTheme.accent),
                    SizedBox(width: 8),
                    Text('View Receipt'),
                  ]),
                ),
                const PopupMenuItem(
                  value: 'print',
                  child: Row(children: [
                    Icon(Icons.print_rounded, size: 16, color: AppTheme.textSecondary),
                    SizedBox(width: 8),
                    Text('Quick Print'),
                  ]),
                ),
              ],
              onSelected: (v) {
                if (v == 'view') _viewReceipt();
                if (v == 'print') _quickPrint();
              },
            ),
          ]),
        ),
        if (_expanded && _items != null) ...[
          const Divider(height: 1, color: AppTheme.border),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              children: _items!.map((item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  Text('${item.quantity}×',
                      style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                  const SizedBox(width: 6),
                  Expanded(child: Text(item.productName,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textPrimary))),
                  Text(formatPeso(item.subtotal),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textPrimary)),
                ]),
              )).toList(),
            ),
          ),
        ],
      ]),
    );
  }
}
