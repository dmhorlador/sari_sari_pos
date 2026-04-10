import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/receipt_data.dart';
import '../models/store_settings.dart';
import '../theme.dart';

// ESC/POS command constants
class EscPos {
  static const List<int> init       = [0x1B, 0x40];
  static const List<int> cut        = [0x1D, 0x56, 0x41, 0x10];
  static const List<int> boldOn     = [0x1B, 0x45, 0x01];
  static const List<int> boldOff    = [0x1B, 0x45, 0x00];
  static const List<int> centerOn   = [0x1B, 0x61, 0x01];
  static const List<int> leftOn     = [0x1B, 0x61, 0x00];
  static const List<int> rightOn    = [0x1B, 0x61, 0x02];
  static const List<int> doubleHeight = [0x1B, 0x21, 0x10];
  static const List<int> normalSize = [0x1B, 0x21, 0x00];
  static const List<int> feed1      = [0x0A];
  static const List<int> feed3      = [0x0A, 0x0A, 0x0A];
  static const List<int> underlineOn  = [0x1B, 0x2D, 0x01];
  static const List<int> underlineOff = [0x1B, 0x2D, 0x00];

  static List<int> text(String s) => s.codeUnits;
  static List<int> line(String s) => [...s.codeUnits, 0x0A];

  // Build a left-right padded line (total 32 chars for 58mm / 48 for 80mm)
  static List<int> twoCol(String left, String right, {int width = 32}) {
    final space = width - left.length - right.length;
    final padding = space > 0 ? ' ' * space : ' ';
    return line('$left$padding$right');
  }

  static List<int> divider({int width = 32}) =>
      line('-' * width);

  static List<int> doubleDivider({int width = 32}) =>
      line('=' * width);
}

class ReceiptService {
  static final ReceiptService instance = ReceiptService._();
  ReceiptService._();

  // ── Build raw ESC/POS bytes ─────────────────────────────────
  Uint8List buildEscPosBytes(ReceiptData receipt) {
    final settings = StoreSettings.instance;
    final dateFmt = DateFormat('MMM d, y  h:mm a');
    final List<int> bytes = [];

    void add(List<int> b) => bytes.addAll(b);

    // Init
    add(EscPos.init);
    add(EscPos.feed1);

    // Header
    add(EscPos.centerOn);
    add(EscPos.boldOn);
    add(EscPos.doubleHeight);
    add(EscPos.line(settings.storeName));
    add(EscPos.normalSize);
    add(EscPos.boldOff);
    add(EscPos.line(settings.storeAddress));
    add(EscPos.line('Tel: ${settings.storePhone}'));
    add(EscPos.feed1);

    add(EscPos.doubleDivider());
    add(EscPos.boldOn);
    add(EscPos.line('OFFICIAL RECEIPT'));
    add(EscPos.boldOff);
    add(EscPos.doubleDivider());

    // Receipt info
    add(EscPos.leftOn);
    add(EscPos.line('Receipt #: ${receipt.sale.id.substring(0, 8).toUpperCase()}'));
    add(EscPos.line('Date: ${dateFmt.format(receipt.sale.createdAt)}'));
    if (receipt.customer != null) {
      add(EscPos.line('Customer: ${receipt.customer!.name}'));
    }
    add(EscPos.divider());

    // Items header
    add(EscPos.boldOn);
    add(EscPos.twoCol('ITEM', 'AMOUNT'));
    add(EscPos.boldOff);
    add(EscPos.divider());

    // Line items
    for (final item in receipt.items) {
      // Item name line
      add(EscPos.line(item.productName));
      // Qty x price  =  subtotal
      final qtyPrice = '  ${item.quantity} x ${formatPeso(item.unitPrice)}';
      add(EscPos.twoCol(qtyPrice, formatPeso(item.subtotal)));
    }

    add(EscPos.divider());

    // Totals
    add(EscPos.boldOn);
    add(EscPos.twoCol('TOTAL', formatPeso(receipt.sale.total)));
    add(EscPos.boldOff);

    if (receipt.sale.paymentType == 'cash') {
      add(EscPos.twoCol('Cash', formatPeso(receipt.cashReceived)));
      add(EscPos.boldOn);
      add(EscPos.twoCol('Change', formatPeso(receipt.change)));
      add(EscPos.boldOff);
    } else {
      add(EscPos.boldOn);
      add(EscPos.line('  ** UTANG / CREDIT **'));
      add(EscPos.boldOff);
    }

    add(EscPos.doubleDivider());

    // Footer
    add(EscPos.centerOn);
    add(EscPos.feed1);
    add(EscPos.line('Salamat sa inyong pagbili!'));
    add(EscPos.line('Thank you for your purchase!'));
    add(EscPos.feed1);
    add(EscPos.line('-- Powered by Sari-Sari POS --'));
    add(EscPos.feed3);

    // Cut paper
    add(EscPos.cut);

    return Uint8List.fromList(bytes);
  }

  // ── Build PDF receipt (share / preview) ─────────────────────
  Future<Uint8List> buildPdfBytes(ReceiptData receipt) async {
    final settings = StoreSettings.instance;
    final dateFmt = DateFormat('MMM d, y  h:mm a');
    final doc = pw.Document();

    // 58mm thermal paper width = 164pt (approx)
    const pageWidth = 164.0;
    const pageFormat = PdfPageFormat(pageWidth, double.infinity,
        marginAll: 8);

    final bold = pw.TextStyle(fontWeight: pw.FontWeight.bold);
    final small = const pw.TextStyle(fontSize: 8);
    final smallBold = pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold);
    final normal = const pw.TextStyle(fontSize: 9);
    final normalBold = pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold);
    final divider = pw.Divider(thickness: 0.5, color: PdfColors.black);
    final heavyDivider = pw.Divider(thickness: 1.5, color: PdfColors.black);

    doc.addPage(pw.Page(
      pageFormat: pageFormat,
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          // Store header
          pw.Center(child: pw.Text(settings.storeName,
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold))),
          pw.Center(child: pw.Text(settings.storeAddress, style: small)),
          pw.Center(child: pw.Text('Tel: ${settings.storePhone}', style: small)),
          pw.SizedBox(height: 4),

          heavyDivider,
          pw.Center(child: pw.Text('OFFICIAL RECEIPT', style: normalBold)),
          heavyDivider,

          pw.SizedBox(height: 4),
          pw.Text('Receipt #: ${receipt.sale.id.substring(0, 8).toUpperCase()}',
              style: small),
          pw.Text('Date: ${dateFmt.format(receipt.sale.createdAt)}', style: small),
          if (receipt.customer != null)
            pw.Text('Customer: ${receipt.customer!.name}', style: small),
          pw.SizedBox(height: 4),

          divider,

          // Header row
          pw.Row(children: [
            pw.Expanded(child: pw.Text('ITEM', style: smallBold)),
            pw.Text('QTY', style: smallBold),
            pw.SizedBox(width: 8),
            pw.Text('AMOUNT', style: smallBold),
          ]),
          divider,

          // Items
          ...receipt.items.map((item) => pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 2),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(item.productName, style: normal),
                pw.Row(children: [
                  pw.Expanded(
                    child: pw.Text(
                      '  ${item.quantity} × ${formatPeso(item.unitPrice)}',
                      style: small,
                    ),
                  ),
                  pw.Text(formatPeso(item.subtotal), style: small),
                ]),
              ],
            ),
          )),

          divider,

          // Totals
          pw.Row(children: [
            pw.Expanded(child: pw.Text('TOTAL', style: normalBold)),
            pw.Text(formatPeso(receipt.sale.total), style: normalBold),
          ]),

          if (receipt.sale.paymentType == 'cash') ...[
            pw.Row(children: [
              pw.Expanded(child: pw.Text('Cash', style: normal)),
              pw.Text(formatPeso(receipt.cashReceived), style: normal),
            ]),
            pw.Row(children: [
              pw.Expanded(child: pw.Text('Change', style: normalBold)),
              pw.Text(formatPeso(receipt.change), style: normalBold),
            ]),
          ] else ...[
            pw.Center(
              child: pw.Text('** UTANG / CREDIT **',
                  style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.orange900)),
            ),
          ],

          heavyDivider,
          pw.SizedBox(height: 4),
          pw.Center(child: pw.Text('Salamat sa inyong pagbili!', style: small)),
          pw.Center(child: pw.Text('Thank you for your purchase!', style: small)),
          pw.SizedBox(height: 4),
          pw.Center(child: pw.Text('-- Powered by Sari-Sari POS --',
              style: pw.TextStyle(fontSize: 7, color: PdfColors.grey600))),
          pw.SizedBox(height: 8),
        ],
      ),
    ));

    return doc.save();
  }

  // ── Print via flutter/printing (system dialog, includes Bluetooth) ──
  Future<bool> printPdf(ReceiptData receipt, BuildContext context) async {
    try {
      final pdfBytes = await buildPdfBytes(receipt);
      await Printing.layoutPdf(onLayout: (_) async => pdfBytes);
      return true;
    } catch (e) {
      return false;
    }
  }

  // ── Share PDF via share sheet ─────────────────────────────────
  Future<void> sharePdf(ReceiptData receipt) async {
    final pdfBytes = await buildPdfBytes(receipt);
    final receiptNum = receipt.sale.id.substring(0, 8).toUpperCase();
    await Printing.sharePdf(bytes: pdfBytes, filename: 'receipt_$receiptNum.pdf');
  }
}
