import 'package:pdf/pdf.dart';
import 'package:pdf/pdf.dart' as pw;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PdfExportService {
  static Future<void> generateAndExportPdf(
    Map<String, dynamic> receiptData, {
    bool isDark = false, 
  }) async {
    final pdf = pw.Document();

    final merchantName = receiptData['merchant_name'] ?? 'STARBUCKS®';
    final merchantAddress = receiptData['merchant_address'] ?? '123 Main Street, Phnom Penh';
    final receiptDate = receiptData['receipt_date'] ?? '2026-09-20';
    final receiptId = receiptData['receipt_id'] ?? '#R-000245';
    final items = receiptData['items'] as List? ?? [];
    final subtotal = receiptData['subtotal']?.toString() ?? '7.80';
    final tax = receiptData['tax_amount']?.toString() ?? '0.55';
    final total = receiptData['total_amount']?.toString() ?? '8.35';

    final pw.PdfColor bgColor = isDark ? const PdfColor.fromInt(0xFF111522) : PdfColors.white;
    final pw.PdfColor textColor = isDark ? PdfColors.white : const PdfColor.fromInt(0xFF171938);
    final pw.PdfColor subTextColor = isDark ? PdfColors.grey300 : PdfColors.grey700;
    final pw.PdfColor boxColor = isDark ? const PdfColor.fromInt(0xFF1E2744) : PdfColors.blue100;
    final pw.PdfColor dividerColor = isDark ? const PdfColor.fromInt(0xFF2A3350) : PdfColors.grey300;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Container(
            padding: const pw.EdgeInsets.all(24),
            decoration: pw.BoxDecoration(
              color: bgColor,
            ),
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
                          color: textColor,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        merchantAddress,
                        style: pw.TextStyle(fontSize: 12, color: subTextColor),
                      ),
                      pw.SizedBox(height: 16),
                      pw.Divider(color: dividerColor),
                    ],
                  ),
                ),
                pw.SizedBox(height: 12),

                
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Date:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: textColor)),
                    pw.Text(receiptDate, style: pw.TextStyle(color: textColor)),
                  ],
                ),
                pw.SizedBox(height: 6),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Receipt ID:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: textColor)),
                    pw.Text(receiptId, style: pw.TextStyle(color: textColor)),
                  ],
                ),
                pw.SizedBox(height: 16),
                pw.Divider(color: dividerColor),
                pw.SizedBox(height: 12),

                // Items Table Header
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Expanded(flex: 3, child: pw.Text('Item', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: textColor))),
                    pw.Expanded(child: pw.Text('Qty', textAlign: pw.TextAlign.center, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: textColor))),
                    pw.Text('Price', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: textColor)),
                  ],
                ),
                pw.SizedBox(height: 8),

                // Items List
                ...items.map((item) {
                  return pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 4),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Expanded(flex: 3, child: pw.Text(item['item_name'] ?? item['name'] ?? '', style: pw.TextStyle(color: textColor))),
                        pw.Expanded(child: pw.Text('${item['quantity'] ?? item['qty'] ?? 1}', textAlign: pw.TextAlign.center, style: pw.TextStyle(color: textColor))),
                        pw.Text('\$${item['unit_price'] ?? item['price'] ?? '0.00'}', style: pw.TextStyle(color: textColor)),
                      ],
                    ),
                  );
                }),

                pw.SizedBox(height: 16),
                pw.Divider(color: dividerColor),
                pw.SizedBox(height: 12),

                // Subtotal, Tax, Total
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Subtotal', style: pw.TextStyle(color: textColor)),
                    pw.Text('\$$subtotal', style: pw.TextStyle(color: textColor)),
                  ],
                ),
                pw.SizedBox(height: 6),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Tax', style: pw.TextStyle(color: textColor)),
                    pw.Text('\$$tax', style: pw.TextStyle(color: textColor)),
                  ],
                ),
                pw.SizedBox(height: 12),
                pw.Container(
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    color: boxColor,
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Total', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16, color: textColor)),
                      pw.Text('\$$total', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16, color: textColor)),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    // បង្ហាញផ្ទាំង Preview, Print ឬ Save
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Receipt_${receiptId.replaceAll('#', '')}.pdf',
    );
  }
}