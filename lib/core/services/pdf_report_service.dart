import 'dart:io';
import 'dart:ui';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../models/category_model.dart';
import '../../models/transaction_model.dart';
import '../utils/formatters.dart';

class PdfReportService {
  static Future<String> generateAndShareMonthlyReport({
    required String userName,
    required DateTime month,
    required List<TransactionModel> transactions,
    required Map<int, CategoryModel> categoryMap,
    Rect? sharePositionOrigin,
  }) async {
    final scoped = transactions
        .where(
          (t) => t.date.year == month.year && t.date.month == month.month,
        )
        .toList();

    double totalIncome = 0;
    double totalExpense = 0;
    final categoryTotals = <int, double>{};

    for (final t in scoped) {
      if (t.type == 'income') {
        totalIncome += t.amount;
      } else {
        totalExpense += t.amount;
        final cid = t.categoryId ?? -1;
        categoryTotals[cid] = (categoryTotals[cid] ?? 0) + t.amount;
      }
    }

    final sortedCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final doc = pw.Document();
    final monthLabel = DateFormatter.formatMonthYear(month);
    final net = totalIncome - totalExpense;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(18),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#9B51E0'),
              borderRadius: pw.BorderRadius.circular(14),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Finzy Financial Summary',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      '$userName • $monthLabel',
                      style: const pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                pw.Text(
                  'Offline Statement',
                  style: const pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Row(
            children: [
              _summaryBox('Total Income', _pdfInr(totalIncome), '#2ECC71'),
              pw.SizedBox(width: 10),
              _summaryBox('Total Expense', _pdfInr(totalExpense), '#FF5252'),
              pw.SizedBox(width: 10),
              _summaryBox('Monthly Net', _pdfInr(net), '#1E293B'),
            ],
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'Top Spending Categories',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          if (sortedCategories.isEmpty)
            pw.Text('No expense transactions recorded for $monthLabel.')
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              headers: const ['Category', 'Amount', 'Share'],
              data: sortedCategories.map((entry) {
                final name = entry.key == -1
                    ? 'Uncategorized'
                    : (categoryMap[entry.key]?.name ?? 'Uncategorized');
                final pct = totalExpense > 0
                    ? '${((entry.value / totalExpense) * 100).toStringAsFixed(1)}%'
                    : '0%';
                return [name, _pdfInr(entry.value), pct];
              }).toList(),
            ),
          pw.SizedBox(height: 20),
          pw.Text(
            'Transactions (${scoped.length})',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          if (scoped.isEmpty)
            pw.Text('No transactions in $monthLabel.')
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),
              cellStyle: const pw.TextStyle(fontSize: 9.5),
              headers: const ['Date', 'Type', 'Category', 'Mode', 'Amount', 'Note'],
              data: scoped.take(100).map((t) {
                final catName = t.categoryId != null
                    ? (categoryMap[t.categoryId]?.name ?? 'Uncategorized')
                    : 'Uncategorized';
                return [
                  DateFormatter.formatFullDate(t.date),
                  t.type.toUpperCase(),
                  catName,
                  t.paymentMode,
                  _pdfInr(t.amount),
                  t.merchantName ?? t.note ?? '',
                ];
              }).toList(),
            ),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyy_MM').format(month);
    final file = File(p.join(dir.path, 'finzy_report_$stamp.pdf'));
    await file.writeAsBytes(await doc.save(), flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: 'Finzy Monthly Summary - $monthLabel',
        text: 'Finzy monthly financial report for $monthLabel',
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
    return file.path;
  }

  static pw.Widget _summaryBox(String label, String value, String hex) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColor.fromHex('#E2E8F0')),
          borderRadius: pw.BorderRadius.circular(10),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 10,
                color: PdfColor.fromHex('#64748B'),
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromHex(hex),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _pdfInr(double amount) {
    final formatted = NumberFormat.currency(
      locale: 'en_IN',
      symbol: 'INR ',
      decimalDigits: 0,
    ).format(amount.abs());
    return amount < 0 ? '-$formatted' : formatted;
  }
}
