// File: lib/services/receipt_service.dart
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/transaction_model.dart';

class ReceiptService {
  static String _rupiah(num amount) =>
      'Rp ${amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

  static String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} '
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

  static PdfPageFormat receiptFormatFor(StoreTransaction tx) {
    final height = 250.0 + (tx.items.length * 28.0);
    return PdfPageFormat(58 * PdfPageFormat.mm, height);
  }

  static Future<Uint8List> buildReceiptPdf(StoreTransaction tx) async {
    final doc = pw.Document();
    final regular = pw.Font.courier();
    final bold = pw.Font.courierBold();
    final cashTx = tx is CashTransaction ? tx : null;
    final pageFormat = receiptFormatFor(tx);

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Center(
                child: pw.Text(
                  'KASIR SWALAYAN',
                  style: pw.TextStyle(font: bold, fontSize: 11),
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Center(
                child: pw.Text(
                  'Struk Pembayaran Resmi',
                  style: pw.TextStyle(font: regular, fontSize: 7.5),
                ),
              ),
              _dashedDivider(regular),
              _pdfRow('No. Struk', tx.receiptNumber, font: regular, fontSize: 7.5),
              _pdfRow('Tanggal', _formatDate(tx.date), font: regular, fontSize: 7.5),
              _pdfRow('Kasir', tx.employeeName, font: regular, fontSize: 7.5),
              _pdfRow('Metode', tx.getPaymentMethod(), font: regular, fontSize: 7.5),
              _dashedDivider(regular),
              ...tx.items.map(
                (item) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 4),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        item.name,
                        style: pw.TextStyle(font: bold, fontSize: 8),
                      ),
                      _pdfRow(
                        '${item.quantity} x ${_rupiah(item.price)}',
                        _rupiah(item.subtotal),
                        font: regular,
                        fontSize: 7.5,
                      ),
                    ],
                  ),
                ),
              ),
              _dashedDivider(regular),
              _pdfRow(
                'Total Item',
                '${tx.totalItemCount} pcs',
                font: regular,
                fontSize: 8,
              ),
              pw.SizedBox(height: 2),
              _pdfRow(
                'TOTAL',
                _rupiah(tx.totalAmount),
                font: bold,
                fontSize: 9.5,
              ),
              if (cashTx != null && cashTx.cashReceived != null) ...[
                pw.SizedBox(height: 2),
                _pdfRow(
                  'Tunai',
                  _rupiah(cashTx.cashReceived!),
                  font: regular,
                  fontSize: 8,
                ),
                _pdfRow(
                  'Kembalian',
                  _rupiah(cashTx.effectiveChange ?? 0),
                  font: bold,
                  fontSize: 8,
                ),
              ] else ...[
                pw.SizedBox(height: 2),
                _pdfRow(
                  'Status',
                  'LUNAS (${tx.getPaymentMethod()})',
                  font: bold,
                  fontSize: 8,
                ),
              ],
              _dashedDivider(regular),
              pw.SizedBox(height: 2),
              pw.Center(
                child: pw.Text(
                  'Terima kasih telah berbelanja!',
                  style: pw.TextStyle(font: bold, fontSize: 8),
                  textAlign: pw.TextAlign.center,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Center(
                child: pw.Text(
                  'Barang yang sudah dibeli tidak dapat ditukar/dikembalikan.',
                  style: pw.TextStyle(font: regular, fontSize: 6.5),
                  textAlign: pw.TextAlign.center,
                ),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  static pw.Widget _dashedDivider(pw.Font font) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 4),
        child: pw.Text(
          '--------------------------------',
          style: pw.TextStyle(font: font, fontSize: 7.5),
          maxLines: 1,
        ),
      );

  static pw.Widget _pdfRow(
    String left,
    String right, {
    required pw.Font font,
    double fontSize = 8,
  }) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 1),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Text(
                left,
                style: pw.TextStyle(font: font, fontSize: fontSize),
              ),
            ),
            pw.SizedBox(width: 6),
            pw.Text(
              right,
              style: pw.TextStyle(font: font, fontSize: fontSize),
            ),
          ],
        ),
      );

  static Future<void> openPreview(
    BuildContext context,
    StoreTransaction transaction,
  ) {
    return Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReceiptPreviewPage(transaction: transaction),
      ),
    );
  }
}

class ReceiptPreviewPage extends StatelessWidget {
  const ReceiptPreviewPage({super.key, required this.transaction});

  final StoreTransaction transaction;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F7F5),
        title: const Text(
          'Pratinjau Struk',
          style: TextStyle(
            color: Color(0xFF19342C),
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: PdfPreview(
        build: (_) => ReceiptService.buildReceiptPdf(transaction),
        initialPageFormat: ReceiptService.receiptFormatFor(transaction),
        pdfFileName: 'Struk_${transaction.receiptNumber}.pdf',
        allowPrinting: true,
        allowSharing: true,
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
        loadingWidget: const Center(
          child: CircularProgressIndicator(color: Color(0xFF08745F)),
        ),
      ),
    );
  }
}