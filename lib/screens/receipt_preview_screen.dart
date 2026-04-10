import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/receipt_data.dart';
import '../models/store_settings.dart';
import '../services/receipt_service.dart';
import '../services/printer_manager.dart';
import '../theme.dart';

class ReceiptPreviewScreen extends StatefulWidget {
  final ReceiptData receipt;

  const ReceiptPreviewScreen({super.key, required this.receipt});

  @override
  State<ReceiptPreviewScreen> createState() => _ReceiptPreviewScreenState();
}

class _ReceiptPreviewScreenState extends State<ReceiptPreviewScreen>
    with SingleTickerProviderStateMixin {
  bool _printing = false;
  bool _sharing = false;
  late final AnimationController _slideCtrl;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _slideCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
    _slideAnim = Tween<Offset>(
        begin: const Offset(0, 0.18), end: Offset.zero)
        .animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOutCubic));
    _slideCtrl.forward();
  }

  @override
  void dispose() {
    _slideCtrl.dispose();
    super.dispose();
  }

  Future<void> _printBluetooth() async {
    setState(() => _printing = true);
    final bytes = ReceiptService.instance.buildEscPosBytes(widget.receipt);
    final ok = await PrinterManager.instance.printBytes(bytes);
    if (!mounted) return;
    setState(() => _printing = false);

    if (!ok) {
      // No printer connected — show selection sheet
      final result = await showModalBottomSheet<dynamic>(
        context: context,
        backgroundColor: AppTheme.surface,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (_) => const PrinterSelectionSheet(),
      );
      if (result != null && mounted) {
        // Retry after connecting
        setState(() => _printing = true);
        final bytes2 = ReceiptService.instance.buildEscPosBytes(widget.receipt);
        await PrinterManager.instance.printBytes(bytes2);
        if (mounted) setState(() => _printing = false);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('✓ Sent to printer!'),
        backgroundColor: AppTheme.success,
        duration: Duration(seconds: 2),
      ));
    }
  }

  Future<void> _printPdf() async {
    setState(() => _printing = true);
    await ReceiptService.instance.printPdf(widget.receipt, context);
    if (mounted) setState(() => _printing = false);
  }

  Future<void> _share() async {
    setState(() => _sharing = true);
    await ReceiptService.instance.sharePdf(widget.receipt);
    if (mounted) setState(() => _sharing = false);
  }

  void _selectPrinter() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => const PrinterSelectionSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080808),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Receipt'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            onPressed: _selectPrinter,
            icon: const Icon(Icons.bluetooth_rounded),
            color: AppTheme.accent,
            tooltip: 'Pair Printer',
          ),
        ],
      ),
      body: Column(children: [
        // Receipt paper
        Expanded(
          child: Center(
            child: SlideTransition(
              position: _slideAnim,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: _ReceiptPaper(receipt: widget.receipt),
              ),
            ),
          ),
        ),

        // Action bar
        _ActionBar(
          printing: _printing,
          sharing: _sharing,
          onBluetooth: _printBluetooth,
          onPdf: _printPdf,
          onShare: _share,
        ),
      ]),
    );
  }
}

// ── The actual receipt paper visual ────────────────────────────
class _ReceiptPaper extends StatelessWidget {
  final ReceiptData receipt;
  const _ReceiptPaper({required this.receipt});

  @override
  Widget build(BuildContext context) {
    final settings = StoreSettings.instance;
    final dateFmt = DateFormat('MMM d, y  h:mm a');
    final receiptNo = receipt.sale.id.substring(0, 8).toUpperCase();
    final isCredit = receipt.sale.paymentType == 'credit';

    return Container(
      width: 280,
      decoration: const BoxDecoration(
        color: Color(0xFFFAF9F6),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(4),
          bottom: Radius.circular(4),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(children: [
        // Torn top edge
        _TornEdge(top: true),

        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          child: Column(children: [
            // Store name
            const SizedBox(height: 8),
            Text(settings.storeName,
                style: const TextStyle(
                  fontFamily: 'Courier',
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1A1A1A),
                  letterSpacing: -0.3,
                ),
                textAlign: TextAlign.center),
            const SizedBox(height: 3),
            Text(settings.storeAddress,
                style: const TextStyle(
                  fontFamily: 'Courier',
                  fontSize: 10,
                  color: Color(0xFF555555),
                ),
                textAlign: TextAlign.center),
            Text('Tel: ${settings.storePhone}',
                style: const TextStyle(
                  fontFamily: 'Courier',
                  fontSize: 10,
                  color: Color(0xFF555555),
                ),
                textAlign: TextAlign.center),
            const SizedBox(height: 10),

            _ReceiptDivider(double: true),

            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text('OFFICIAL RECEIPT',
                  style: const TextStyle(
                    fontFamily: 'Courier',
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1A1A1A),
                    letterSpacing: 1.5,
                  )),
            ),

            _ReceiptDivider(double: true),
            const SizedBox(height: 8),

            // Meta
            _ReceiptRow('Receipt #', receiptNo, mono: true),
            _ReceiptRow('Date', dateFmt.format(receipt.sale.createdAt)),
            if (receipt.customer != null)
              _ReceiptRow('Customer', receipt.customer!.name),
            const SizedBox(height: 6),

            _ReceiptDivider(),
            const SizedBox(height: 4),

            // Column headers
            Row(children: [
              const Expanded(
                flex: 3,
                child: Text('ITEM',
                    style: TextStyle(
                      fontFamily: 'Courier',
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1A1A1A),
                    )),
              ),
              const Text('QTY',
                  style: TextStyle(
                    fontFamily: 'Courier',
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1A1A1A),
                  )),
              const SizedBox(width: 8),
              SizedBox(
                width: 60,
                child: const Text('AMOUNT',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: 'Courier',
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1A1A1A),
                    )),
              ),
            ]),
            const SizedBox(height: 4),
            _ReceiptDivider(),

            // Items
            ...receipt.items.map((item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    flex: 3,
                    child: Text(item.productName,
                        style: const TextStyle(
                          fontFamily: 'Courier',
                          fontSize: 10,
                          color: Color(0xFF2A2A2A),
                        )),
                  ),
                  Text('${item.quantity}',
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontSize: 10,
                        color: Color(0xFF2A2A2A),
                      )),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 60,
                    child: Text(formatPeso(item.subtotal),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontFamily: 'Courier',
                          fontSize: 10,
                          color: Color(0xFF2A2A2A),
                        )),
                  ),
                ]),
                Row(children: [
                  const SizedBox(width: 8),
                  Text('${item.quantity} × ${formatPeso(item.unitPrice)}',
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontSize: 9,
                        color: Color(0xFF888888),
                      )),
                ]),
              ]),
            )),

            _ReceiptDivider(),
            const SizedBox(height: 6),

            // Total
            Row(children: [
              const Expanded(
                child: Text('TOTAL',
                    style: TextStyle(
                      fontFamily: 'Courier',
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1A1A1A),
                    )),
              ),
              Text(formatPeso(receipt.sale.total),
                  style: const TextStyle(
                    fontFamily: 'Courier',
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1A1A1A),
                  )),
            ]),
            const SizedBox(height: 4),

            if (!isCredit) ...[
              _ReceiptRow('Cash', formatPeso(receipt.cashReceived)),
              Row(children: [
                const Expanded(
                  child: Text('Change',
                      style: TextStyle(
                        fontFamily: 'Courier',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2DC653),
                      )),
                ),
                Text(formatPeso(receipt.change),
                    style: const TextStyle(
                      fontFamily: 'Courier',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2DC653),
                    )),
              ]),
            ] else ...[
              Container(
                margin: const EdgeInsets.symmetric(vertical: 6),
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: const BoxDecoration(
                  border: Border.symmetric(
                    horizontal: BorderSide(color: Color(0xFFFF6B35), width: 1)),
                ),
                child: Center(
                  child: Text('** UTANG / CREDIT **',
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFF6B35),
                        letterSpacing: 1,
                      )),
                ),
              ),
            ],

            const SizedBox(height: 10),
            _ReceiptDivider(double: true),
            const SizedBox(height: 10),

            // Footer
            const Text('Salamat sa inyong pagbili!',
                style: TextStyle(
                  fontFamily: 'Courier',
                  fontSize: 10,
                  color: Color(0xFF555555),
                ),
                textAlign: TextAlign.center),
            const Text('Thank you for your purchase!',
                style: TextStyle(
                  fontFamily: 'Courier',
                  fontSize: 10,
                  color: Color(0xFF555555),
                ),
                textAlign: TextAlign.center),

            const SizedBox(height: 8),
            const Text('— Powered by Sari-Sari POS —',
                style: TextStyle(
                  fontFamily: 'Courier',
                  fontSize: 8,
                  color: Color(0xFFAAAAAA),
                ),
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
          ]),
        ),

        // Torn bottom edge
        _TornEdge(top: false),
      ]),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final bool mono;
  const _ReceiptRow(this.label, this.value, {this.mono = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(children: [
        Expanded(
          child: Text(label,
              style: const TextStyle(
                fontFamily: 'Courier', fontSize: 10, color: Color(0xFF777777))),
        ),
        Text(value,
            style: TextStyle(
              fontFamily: 'Courier',
              fontSize: 10,
              color: const Color(0xFF2A2A2A),
              fontWeight: mono ? FontWeight.w700 : FontWeight.normal,
            )),
      ]),
    );
  }
}

class _ReceiptDivider extends StatelessWidget {
  final bool double;
  const _ReceiptDivider({this.double = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: const Color(0xFF333333),
            width: double ? 2 : 0.5,
            style: double ? BorderStyle.solid : BorderStyle.solid,
          ),
        ),
      ),
    );
  }
}

// Torn paper edge using a CustomPainter
class _TornEdge extends StatelessWidget {
  final bool top;
  const _TornEdge({required this.top});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 14,
      width: double.infinity,
      child: CustomPaint(
        painter: _TornEdgePainter(top: top),
      ),
    );
  }
}

class _TornEdgePainter extends CustomPainter {
  final bool top;
  const _TornEdgePainter({required this.top});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFAF9F6)
      ..style = PaintingStyle.fill;

    final path = Path();
    const tearH = 8.0;
    const step = 14.0;

    if (top) {
      path.moveTo(0, size.height);
      var x = 0.0;
      var up = true;
      while (x < size.width) {
        x += step;
        path.lineTo(x.clamp(0, size.width), up ? 0 : tearH);
        up = !up;
      }
      path.lineTo(size.width, size.height);
      path.close();
    } else {
      path.moveTo(0, 0);
      var x = 0.0;
      var up = true;
      while (x < size.width) {
        x += step;
        path.lineTo(x.clamp(0, size.width), up ? size.height : size.height - tearH);
        up = !up;
      }
      path.lineTo(size.width, 0);
      path.close();
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_) => false;
}

// ── Action bar ─────────────────────────────────────────────────
class _ActionBar extends StatelessWidget {
  final bool printing;
  final bool sharing;
  final VoidCallback onBluetooth;
  final VoidCallback onPdf;
  final VoidCallback onShare;

  const _ActionBar({
    required this.printing,
    required this.sharing,
    required this.onBluetooth,
    required this.onPdf,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final printerName = StoreSettings.instance.pairedPrinterName;

    return Container(
      padding: EdgeInsets.fromLTRB(
          16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (printerName != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppTheme.success.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.success.withOpacity(0.3)),
            ),
            child: Row(children: [
              const Icon(Icons.bluetooth_connected_rounded,
                  color: AppTheme.success, size: 16),
              const SizedBox(width: 8),
              Text(printerName,
                  style: const TextStyle(color: AppTheme.success,
                      fontSize: 13, fontWeight: FontWeight.w600)),
              const Spacer(),
              Text('Ready', style: TextStyle(
                  color: AppTheme.success.withOpacity(0.7), fontSize: 11)),
            ]),
          ),
        ],

        Row(children: [
          // Bluetooth print
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: printing ? null : onBluetooth,
              icon: printing
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.print_rounded, size: 18),
              label: Text(printing ? 'Printing...' : '🖨️ Print'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // PDF system print
          Expanded(
            child: OutlinedButton.icon(
              onPressed: printing ? null : onPdf,
              icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
              label: const Text('PDF'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.textPrimary,
                side: const BorderSide(color: AppTheme.border),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Share
          Expanded(
            child: OutlinedButton.icon(
              onPressed: sharing ? null : onShare,
              icon: sharing
                  ? const SizedBox(width: 14, height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.share_rounded, size: 16),
              label: const Text('Share'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.accent,
                side: BorderSide(color: AppTheme.accent.withOpacity(0.5)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ]),
      ]),
    );
  }
}
