import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../theme.dart';

class BarcodeScannerSheet extends StatefulWidget {
  final void Function(String barcode) onScanned;

  const BarcodeScannerSheet({super.key, required this.onScanned});

  @override
  State<BarcodeScannerSheet> createState() => _BarcodeScannerSheetState();
}

class _BarcodeScannerSheetState extends State<BarcodeScannerSheet> {
  final MobileScannerController _controller = MobileScannerController();
  bool _scanned = false;
  bool _torchOn = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_scanned) return;
    final barcode = capture.barcodes.firstOrNull?.rawValue;
    if (barcode != null) {
      setState(() => _scanned = true);
      Navigator.pop(context);
      widget.onScanned(barcode);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.65,
      child: Column(children: [
        // Handle bar
        Container(
          margin: const EdgeInsets.symmetric(vertical: 12),
          width: 40, height: 4,
          decoration: BoxDecoration(
            color: AppTheme.border,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Text('Scan Barcode', style: Theme.of(context).textTheme.titleLarge),
            const Spacer(),
            IconButton(
              onPressed: () {
                _controller.toggleTorch();
                setState(() => _torchOn = !_torchOn);
              },
              icon: Icon(
                _torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                color: _torchOn ? AppTheme.accent : AppTheme.textSecondary,
              ),
            ),
          ]),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Stack(children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              child: MobileScanner(
                controller: _controller,
                onDetect: _onDetect,
              ),
            ),
            // Scan overlay
            Center(
              child: Container(
                width: 240,
                height: 160,
                decoration: BoxDecoration(
                  border: Border.all(color: AppTheme.accent, width: 3),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Stack(children: [
                  // Corner decorations
                  ..._corners(),
                ]),
              ),
            ),
            Positioned(
              bottom: 24,
              left: 0, right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('Point camera at barcode',
                      style: TextStyle(color: Colors.white, fontSize: 13)),
                ),
              ),
            ),
          ]),
        ),

        // Manual barcode entry
        Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16,
              MediaQuery.of(context).viewInsets.bottom + 16),
          child: _ManualBarcodeInput(onSubmit: (code) {
            Navigator.pop(context);
            widget.onScanned(code);
          }),
        ),
      ]),
    );
  }

  List<Widget> _corners() {
    return [
      Positioned(top: -1, left: -1, child: _CornerDeco(corner: 'tl')),
      Positioned(top: -1, right: -1, child: _CornerDeco(corner: 'tr')),
      Positioned(bottom: -1, left: -1, child: _CornerDeco(corner: 'bl')),
      Positioned(bottom: -1, right: -1, child: _CornerDeco(corner: 'br')),
    ];
  }
}

class _CornerDeco extends StatelessWidget {
  final String corner;
  const _CornerDeco({required this.corner});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 24, height: 24,
      child: CustomPaint(
        painter: _CornerPainter(corner: corner),
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  final String corner;
  _CornerPainter({required this.corner});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.accent
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const len = 16.0;
    switch (corner) {
      case 'tl':
        canvas.drawLine(const Offset(0, len), Offset.zero, paint);
        canvas.drawLine(Offset.zero, const Offset(len, 0), paint);
        break;
      case 'tr':
        canvas.drawLine(Offset(size.width - len, 0), Offset(size.width, 0), paint);
        canvas.drawLine(Offset(size.width, 0), Offset(size.width, len), paint);
        break;
      case 'bl':
        canvas.drawLine(Offset(0, size.height - len), Offset(0, size.height), paint);
        canvas.drawLine(Offset(0, size.height), Offset(len, size.height), paint);
        break;
      case 'br':
        canvas.drawLine(Offset(size.width, size.height - len),
            Offset(size.width, size.height), paint);
        canvas.drawLine(Offset(size.width, size.height),
            Offset(size.width - len, size.height), paint);
        break;
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

class _ManualBarcodeInput extends StatefulWidget {
  final void Function(String) onSubmit;
  const _ManualBarcodeInput({required this.onSubmit});

  @override
  State<_ManualBarcodeInput> createState() => _ManualBarcodeInputState();
}

class _ManualBarcodeInputState extends State<_ManualBarcodeInput> {
  final _ctrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(
        child: TextField(
          controller: _ctrl,
          decoration: const InputDecoration(
            hintText: 'Enter barcode manually...',
            prefixIcon: Icon(Icons.keyboard_alt_outlined, size: 18),
            isDense: true,
          ),
          keyboardType: TextInputType.number,
          onSubmitted: (v) {
            if (v.isNotEmpty) widget.onSubmit(v);
          },
        ),
      ),
      const SizedBox(width: 8),
      ElevatedButton(
        onPressed: () {
          if (_ctrl.text.isNotEmpty) widget.onSubmit(_ctrl.text);
        },
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16)),
        child: const Text('Search'),
      ),
    ]);
  }
}
