import 'package:flutter/material.dart';
import '../models/models.dart';
import '../database/database_helper.dart';
import '../theme.dart';
import 'package:intl/intl.dart';

class CreditsScreen extends StatefulWidget {
  const CreditsScreen({super.key});

  @override
  State<CreditsScreen> createState() => _CreditsScreenState();
}

class _CreditsScreenState extends State<CreditsScreen> {
  List<Customer> _customers = [];
  Map<String, double> _balances = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final customers = await DatabaseHelper.instance.getAllCustomers();
    final balances = <String, double>{};
    for (final c in customers) {
      balances[c.id] = await DatabaseHelper.instance.getTotalUnpaidCredit(c.id);
    }
    setState(() {
      _customers = customers;
      _balances = balances;
      _loading = false;
    });
  }

  double get _totalOutstanding => _balances.values.fold(0, (a, b) => a + b);

  void _showAddCustomer() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('New Customer'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Name')),
          const SizedBox(height: 12),
          TextField(controller: phoneCtrl,
              decoration: const InputDecoration(labelText: 'Phone (optional)'),
              keyboardType: TextInputType.phone),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              final customer = Customer(
                  name: nameCtrl.text.trim(), phone: phoneCtrl.text.trim());
              await DatabaseHelper.instance.insertCustomer(customer);
              if (!mounted) return;
              Navigator.pop(context);
              _load();
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Utang Tracker'),
        actions: [
          IconButton(
            onPressed: _showAddCustomer,
            icon: const Icon(Icons.person_add_outlined),
            color: AppTheme.accent,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Total outstanding banner
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppTheme.credit.withOpacity(0.2), AppTheme.credit.withOpacity(0.05)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.credit.withOpacity(0.4)),
                  ),
                  child: Row(children: [
                    const Text('💸', style: TextStyle(fontSize: 36)),
                    const SizedBox(width: 12),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Total Outstanding',
                          style: Theme.of(context).textTheme.bodyMedium),
                      Text(formatPeso(_totalOutstanding),
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              color: AppTheme.credit, fontWeight: FontWeight.w800)),
                    ]),
                    const Spacer(),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text('${_customers.where((c) => (_balances[c.id] ?? 0) > 0).length} customers',
                          style: Theme.of(context).textTheme.bodyMedium),
                      Text('with utang', style: Theme.of(context).textTheme.bodyMedium),
                    ]),
                  ]),
                ),

                Expanded(
                  child: _customers.isEmpty
                      ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('👥', style: TextStyle(fontSize: 48)),
                            const SizedBox(height: 12),
                            Text('No customers yet',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: AppTheme.textSecondary)),
                          ]))
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                          itemCount: _customers.length,
                          itemBuilder: (ctx, i) => _CustomerCreditTile(
                            customer: _customers[i],
                            balance: _balances[_customers[i].id] ?? 0,
                            onTap: () => _showCustomerDetail(_customers[i]),
                          ),
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddCustomer,
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Add Customer'),
      ),
    );
  }

  void _showCustomerDetail(Customer customer) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerDetailScreen(
            customer: customer, onUpdate: _load),
      ),
    );
  }
}

class _CustomerCreditTile extends StatelessWidget {
  final Customer customer;
  final double balance;
  final VoidCallback onTap;

  const _CustomerCreditTile(
      {required this.customer, required this.balance, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasBalance = balance > 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasBalance ? AppTheme.credit.withOpacity(0.4) : AppTheme.border),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: hasBalance
              ? AppTheme.credit.withOpacity(0.2)
              : AppTheme.success.withOpacity(0.2),
          child: Text(
            customer.name[0].toUpperCase(),
            style: TextStyle(
              color: hasBalance ? AppTheme.credit : AppTheme.success,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        title: Text(customer.name, style: Theme.of(context).textTheme.titleMedium),
        subtitle: customer.phone?.isNotEmpty == true
            ? Text(customer.phone!, style: Theme.of(context).textTheme.bodyMedium)
            : null,
        trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(
            hasBalance ? formatPeso(balance) : 'Bayad na',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: hasBalance ? AppTheme.credit : AppTheme.success,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary, size: 20),
        ]),
      ),
    );
  }
}

// ── Customer Detail ──────────────────────────────────────────────
class CustomerDetailScreen extends StatefulWidget {
  final Customer customer;
  final VoidCallback onUpdate;

  const CustomerDetailScreen(
      {super.key, required this.customer, required this.onUpdate});

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  List<Credit> _credits = [];
  double _balance = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    _credits = await DatabaseHelper.instance.getCreditsForCustomer(widget.customer.id);
    _balance = await DatabaseHelper.instance.getTotalUnpaidCredit(widget.customer.id);
    setState(() => _loading = false);
  }

  void _markAllPaid() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Mark as Paid'),
        content: Text('Mark all utang of ${widget.customer.name} as bayad?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.success),
            child: const Text('Bayad Na!'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await DatabaseHelper.instance.markAllCreditsForCustomerPaid(widget.customer.id);
      widget.onUpdate();
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.customer.name),
        actions: [
          if (_balance > 0)
            TextButton.icon(
              onPressed: _markAllPaid,
              icon: const Icon(Icons.check_circle_outline_rounded, color: AppTheme.success),
              label: const Text('Bayad Na', style: TextStyle(color: AppTheme.success)),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              // Balance header
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _balance > 0
                      ? AppTheme.credit.withOpacity(0.1)
                      : AppTheme.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _balance > 0
                        ? AppTheme.credit.withOpacity(0.3)
                        : AppTheme.success.withOpacity(0.3),
                  ),
                ),
                child: Row(children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: _balance > 0
                        ? AppTheme.credit.withOpacity(0.2)
                        : AppTheme.success.withOpacity(0.2),
                    child: Text(
                      widget.customer.name[0].toUpperCase(),
                      style: TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w800,
                        color: _balance > 0 ? AppTheme.credit : AppTheme.success,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(widget.customer.name,
                        style: Theme.of(context).textTheme.titleLarge),
                    if (widget.customer.phone?.isNotEmpty == true)
                      Text(widget.customer.phone!,
                          style: Theme.of(context).textTheme.bodyMedium),
                  ])),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(_balance > 0 ? 'Balance' : '✓ Paid',
                        style: Theme.of(context).textTheme.bodyMedium),
                    Text(
                      formatPeso(_balance),
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: _balance > 0 ? AppTheme.credit : AppTheme.success,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ]),
                ]),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Transaction History',
                      style: Theme.of(context).textTheme.titleMedium),
                ),
              ),
              const SizedBox(height: 8),

              Expanded(
                child: _credits.isEmpty
                    ? const Center(child: Text('No transactions yet'))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        itemCount: _credits.length,
                        itemBuilder: (ctx, i) => _CreditTile(credit: _credits[i],
                            onMarkPaid: () async {
                              await DatabaseHelper.instance.markCreditPaid(_credits[i].id);
                              widget.onUpdate();
                              _load();
                            }),
                      ),
              ),
            ]),
    );
  }
}

class _CreditTile extends StatelessWidget {
  final Credit credit;
  final VoidCallback onMarkPaid;

  const _CreditTile({required this.credit, required this.onMarkPaid});

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('MMM d, y • h:mm a');
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: credit.isPaid
              ? AppTheme.success.withOpacity(0.3)
              : AppTheme.credit.withOpacity(0.3),
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(
            credit.isPaid ? Icons.check_circle_rounded : Icons.pending_rounded,
            color: credit.isPaid ? AppTheme.success : AppTheme.credit,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              credit.description ?? 'Utang',
              style: Theme.of(context).textTheme.titleMedium,
              maxLines: 2, overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            formatPeso(credit.amount),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: credit.isPaid ? AppTheme.success : AppTheme.credit,
              fontWeight: FontWeight.w700,
            ),
          ),
        ]),
        const SizedBox(height: 4),
        Row(children: [
          Text(fmt.format(credit.createdAt),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12)),
          const Spacer(),
          if (!credit.isPaid)
            GestureDetector(
              onTap: onMarkPaid,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.success.withOpacity(0.4)),
                ),
                child: const Text('Mark Paid',
                    style: TextStyle(color: AppTheme.success, fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ),
            ),
          if (credit.isPaid && credit.paidAt != null)
            Text('Paid ${fmt.format(credit.paidAt!)}',
                style: const TextStyle(color: AppTheme.success, fontSize: 11)),
        ]),
      ]),
    );
  }
}
