
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';


class PdfExportService {
  static Future<void> generateAndExportPdf(Map<String, dynamic> receiptData) async {
    final pdf = pw.Document();

    final merchantName = receiptData['merchant_name'] ?? 'STARBUCKS®';
    final merchantAddress = receiptData['merchant_address'] ?? '123 Main Street, Phnom Penh';
    final receiptDate = receiptData['receipt_date'] ?? '2026-09-20';
    final receiptId = receiptData['receipt_id'] ?? '#R-000245';
    final items = receiptData['items'] as List? ?? [];
    final subtotal = receiptData['subtotal']?.toString() ?? '7.80';
    final tax = receiptData['tax_amount']?.toString() ?? '0.55';
    final total = receiptData['total_amount']?.toString() ?? '8.35';

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Container(
            padding: const pw.EdgeInsets.all(24),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
               
                pw.Center(
                  child: pw.Column(
                    children: [
                      pw.Text(
                        merchantName,
                        style: pw.TextStyle(
                          fontSize: 24,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        merchantAddress,
                        style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700),
                      ),
                      pw.SizedBox(height: 16),
                      pw.Divider(),
                    ],
                  ),
                ),
                pw.SizedBox(height: 12),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Date:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    pw.Text(receiptDate),
                  ],
                ),
                pw.SizedBox(height: 6),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Receipt ID:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    pw.Text(receiptId),
                  ],
                ),
                pw.SizedBox(height: 16),
                pw.Divider(),
                pw.SizedBox(height: 12),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Expanded(flex: 3, child: pw.Text('Item', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                    pw.Expanded(child: pw.Text('Qty', textAlign: pw.TextAlign.center, style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                    pw.Text('Price', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  ],
                ),
                pw.SizedBox(height: 8),

                
                ...items.map((item) {
                  return pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 4),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Expanded(flex: 3, child: pw.Text(item['item_name'] ?? item['name'] ?? '')),
                        pw.Expanded(child: pw.Text('${item['quantity'] ?? item['qty'] ?? 1}', textAlign: pw.TextAlign.center)),
                        pw.Text('\$${item['unit_price'] ?? item['price'] ?? '0.00'}'),
                      ],
                    ),
                  );
                }),

                pw.SizedBox(height: 16),
                pw.Divider(),
                pw.SizedBox(height: 12),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Subtotal'),
                    pw.Text('\$$subtotal'),
                  ],
                ),
                pw.SizedBox(height: 6),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Tax'),
                    pw.Text('\$$tax'),
                  ],
                ),
                pw.SizedBox(height: 12),
                pw.Container(
                  padding: const pw.EdgeInsets.all(8),
                  color: PdfColors.blue100,
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Total', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16)),
                      pw.Text('\$$total', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Receipt_${receiptId.replaceAll('#', '')}.pdf',
    );
  }
}