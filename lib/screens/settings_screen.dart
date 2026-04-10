import 'package:flutter/material.dart';
import '../models/store_settings.dart';
import '../services/printer_manager.dart';
import '../services/receipt_service.dart';
import '../models/receipt_data.dart';
import '../models/models.dart';
import '../theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _addrCtrl;
  late TextEditingController _phoneCtrl;
  bool _hasChanges = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final s = StoreSettings.instance;
    _nameCtrl = TextEditingController(text: s.storeName);
    _addrCtrl = TextEditingController(text: s.storeAddress);
    _phoneCtrl = TextEditingController(text: s.storePhone);
    for (final c in [_nameCtrl, _addrCtrl, _phoneCtrl]) {
      c.addListener(() => setState(() => _hasChanges = true));
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addrCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final s = StoreSettings.instance;
    s.storeName = _nameCtrl.text.trim();
    s.storeAddress = _addrCtrl.text.trim();
    s.storePhone = _phoneCtrl.text.trim();
    await s.save();
    setState(() { _saving = false; _hasChanges = false; });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('✓ Settings saved'),
        backgroundColor: AppTheme.success,
        duration: Duration(seconds: 2),
      ));
    }
  }

  void _showPrinterSheet() async {
    final result = await showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => const PrinterSelectionSheet(),
    );
    if (result != null) setState(() {});
  }

  Future<void> _printTestReceipt() async {
    final s = StoreSettings.instance;

    // Build a dummy receipt
    final fakeSale = Sale(
      id: 'TEST-0000',
      total: 218.00,
      paymentType: 'cash',
      createdAt: DateTime.now(),
    );
    final fakeItems = [
      SaleItem(
        id: '1', saleId: 'TEST', productId: 'p1',
        productName: 'Coke 1.5L', quantity: 2,
        unitPrice: 75.00, subtotal: 150.00,
      ),
      SaleItem(
        id: '2', saleId: 'TEST', productId: 'p2',
        productName: 'Lucky Me Pancit Canton', quantity: 3,
        unitPrice: 14.00, subtotal: 42.00,
      ),
      SaleItem(
        id: '3', saleId: 'TEST', productId: 'p7',
        productName: 'Chippy BBQ', quantity: 1,
        unitPrice: 12.00, subtotal: 12.00,
      ),
    ];

    final receipt = ReceiptData(
      sale: fakeSale,
      items: fakeItems,
      cashReceived: 220.00,
      change: 2.00,
      storeName: s.storeName,
      storeAddress: s.storeAddress,
      storePhone: s.storePhone,
    );

    final bytes = ReceiptService.instance.buildEscPosBytes(receipt);
    final ok = await PrinterManager.instance.printBytes(bytes);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? '✓ Test receipt sent!' : 'No printer connected. Tap to pair.'),
      backgroundColor: ok ? AppTheme.success : AppTheme.warning,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreSettings.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          if (_hasChanges)
            TextButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(width: 16, height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.check_rounded, color: AppTheme.success),
              label: const Text('Save', style: TextStyle(color: AppTheme.success)),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // ── Store Info ─────────────────────────────────────────
          _SectionHeader(icon: '🏪', title: 'Store Information'),
          const SizedBox(height: 10),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'Store Name',
              prefixIcon: Icon(Icons.store_rounded),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _addrCtrl,
            decoration: const InputDecoration(
              labelText: 'Address',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _phoneCtrl,
            decoration: const InputDecoration(
              labelText: 'Phone Number',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 24),

          // ── Printer Settings ───────────────────────────────────
          _SectionHeader(icon: '🖨️', title: 'Thermal Printer'),
          const SizedBox(height: 10),

          Container(
            decoration: BoxDecoration(
              color: AppTheme.surfaceVariant,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(children: [
              // Paired printer status
              ListTile(
                leading: Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: s.pairedPrinterName != null
                        ? AppTheme.success.withOpacity(0.15)
                        : AppTheme.surfaceVariant,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.print_rounded,
                    color: s.pairedPrinterName != null
                        ? AppTheme.success : AppTheme.textSecondary,
                    size: 22,
                  ),
                ),
                title: Text(
                  s.pairedPrinterName ?? 'No printer paired',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: s.pairedPrinterName != null
                        ? AppTheme.textPrimary : AppTheme.textSecondary,
                  ),
                ),
                subtitle: Text(
                  s.pairedPrinterAddress ?? 'Tap to pair a Bluetooth printer',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11),
                ),
                trailing: TextButton(
                  onPressed: _showPrinterSheet,
                  child: Text(
                    s.pairedPrinterName != null ? 'Change' : 'Pair',
                    style: const TextStyle(color: AppTheme.accent),
                  ),
                ),
              ),

              const Divider(height: 1, color: AppTheme.border),

              // Auto print toggle
              SwitchListTile(
                value: s.autoPrintAfterSale,
                onChanged: (v) async {
                  setState(() => s.autoPrintAfterSale = v);
                  await s.save();
                },
                activeColor: AppTheme.primary,
                title: const Text('Auto-print after sale'),
                subtitle: Text(
                  'Automatically print receipt when checkout is confirmed',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11),
                ),
              ),

              const Divider(height: 1, color: AppTheme.border),

              // Test print
              ListTile(
                leading: Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.receipt_long_rounded,
                      color: AppTheme.accent, size: 22),
                ),
                title: const Text('Print test receipt'),
                subtitle: const Text('Verify printer is working correctly',
                    style: TextStyle(fontSize: 11)),
                onTap: _printTestReceipt,
                trailing: const Icon(Icons.chevron_right_rounded,
                    color: AppTheme.textSecondary),
              ),
            ]),
          ),

          const SizedBox(height: 24),

          // ── Paper format info ─────────────────────────────────
          _SectionHeader(icon: '📄', title: 'Supported Printers'),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(children: [
              _InfoRow('Paper width', '58mm or 80mm'),
              _InfoRow('Connection', 'Bluetooth (BLE/Classic)'),
              _InfoRow('Protocol', 'ESC/POS'),
              _InfoRow('Tested with', 'GOOJPRT, Xprinter, Rongta, EPPOS'),
              _InfoRow('PDF fallback', 'Any AirPrint/WiFi printer'),
            ]),
          ),

          const SizedBox(height: 32),
        ]),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String icon;
  final String title;
  const _SectionHeader({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Text(icon, style: const TextStyle(fontSize: 18)),
      const SizedBox(width: 8),
      Text(title, style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(color: AppTheme.textSecondary, fontSize: 13,
              fontWeight: FontWeight.w700)),
    ]);
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Expanded(child: Text(label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12))),
        Text(value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}
