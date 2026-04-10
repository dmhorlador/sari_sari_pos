import 'package:flutter/material.dart';
import '../models/models.dart';
import '../database/database_helper.dart';
import '../theme.dart';

class CheckoutDialog extends StatefulWidget {
  final double total;
  final Future<void> Function(String paymentType, Customer? customer,
      double cashReceived, double change) onCheckout;

  const CheckoutDialog({super.key, required this.total, required this.onCheckout});

  @override
  State<CheckoutDialog> createState() => _CheckoutDialogState();
}

class _CheckoutDialogState extends State<CheckoutDialog> {
  String _paymentType = 'cash';
  Customer? _selectedCustomer;
  List<Customer> _customers = [];
  double _cashReceived = 0;
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    _loadCustomers();
    _cashReceived = widget.total;
  }

  Future<void> _loadCustomers() async {
    final customers = await DatabaseHelper.instance.getAllCustomers();
    setState(() => _customers = customers);
  }

  double get _change => _cashReceived - widget.total;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppTheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('💰', style: TextStyle(fontSize: 40)),
          const SizedBox(height: 8),
          Text('Checkout', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(formatPeso(widget.total),
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  color: AppTheme.accent)),
          const SizedBox(height: 24),

          // Payment type toggle
          Container(
            decoration: BoxDecoration(
              color: AppTheme.surfaceVariant,
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.all(4),
            child: Row(children: [
              _PayTab(
                label: '💵 Cash',
                selected: _paymentType == 'cash',
                onTap: () => setState(() => _paymentType = 'cash'),
              ),
              _PayTab(
                label: '📝 Utang',
                selected: _paymentType == 'credit',
                onTap: () => setState(() => _paymentType = 'credit'),
              ),
            ]),
          ),

          const SizedBox(height: 16),

          // Cash section
          if (_paymentType == 'cash') ...[
            Text('Cash Received', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [formatPeso(widget.total), formatPeso(widget.total + 50),
                formatPeso(widget.total + 100), formatPeso(widget.total + 200)]
                  .map((amt) {
                    final val = double.parse(amt.replaceAll(RegExp(r'[₱,]'), ''));
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: GestureDetector(
                        onTap: () => setState(() => _cashReceived = val),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: _cashReceived == val
                                ? AppTheme.accent.withOpacity(0.2)
                                : AppTheme.surfaceVariant,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: _cashReceived == val
                                  ? AppTheme.accent
                                  : AppTheme.border,
                            ),
                          ),
                          child: Text(amt,
                              style: TextStyle(
                                color: _cashReceived == val
                                    ? AppTheme.accent
                                    : AppTheme.textSecondary,
                                fontSize: 12, fontWeight: FontWeight.w600,
                              )),
                        ),
                      ),
                    );
                  }).toList(),
            ),
            const SizedBox(height: 12),
            if (_change >= 0)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.success.withOpacity(0.3)),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                  Text('Change:', style: Theme.of(context).textTheme.titleMedium),
                  Text(formatPeso(_change),
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: AppTheme.success)),
                ]),
              ),
          ],

          // Credit section
          if (_paymentType == 'credit') ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.credit.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.credit.withOpacity(0.3)),
              ),
              child: const Row(children: [
                Icon(Icons.info_outline_rounded, color: AppTheme.credit, size: 18),
                SizedBox(width: 8),
                Expanded(child: Text('Amount will be added to customer\'s utang tab.',
                    style: TextStyle(color: AppTheme.credit, fontSize: 13))),
              ]),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<Customer>(
              value: _selectedCustomer,
              decoration: const InputDecoration(labelText: 'Select Customer'),
              dropdownColor: AppTheme.surface,
              hint: const Text('Choose customer...'),
              items: _customers.map((c) => DropdownMenuItem(
                value: c,
                child: Text(c.name),
              )).toList(),
              onChanged: (v) => setState(() => _selectedCustomer = v),
            ),
          ],

          const SizedBox(height: 24),

          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.textSecondary,
                  side: const BorderSide(color: AppTheme.border),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: _canCheckout() && !_processing
                    ? _doCheckout : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _paymentType == 'credit'
                      ? AppTheme.credit : AppTheme.success,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _processing
                    ? const SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(_paymentType == 'credit' ? 'Record Utang' : 'Confirm Sale',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ]),
      ),
    );
  }

  bool _canCheckout() {
    if (_paymentType == 'cash') return _cashReceived >= widget.total;
    if (_paymentType == 'credit') return _selectedCustomer != null;
    return false;
  }

  Future<void> _doCheckout() async {
    setState(() => _processing = true);
    await widget.onCheckout(
        _paymentType, _selectedCustomer, _cashReceived, _change.clamp(0, double.infinity));
    if (mounted) Navigator.pop(context);
  }
}

class _PayTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PayTab({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppTheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(label,
                style: TextStyle(
                  color: selected ? Colors.white : AppTheme.textSecondary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 14,
                )),
          ),
        ),
      ),
    );
  }
}
