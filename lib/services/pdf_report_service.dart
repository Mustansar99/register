import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../models/account_type.dart';
import '../models/ledger_entry.dart';
import '../state/register_controller.dart';

/// Generates a detailed, shareable PDF ledger report for a month and tab.
class PdfReportService {
  PdfReportService._();

  static Future<void> generateAndShareReport(
    RegisterController controller,
  ) async {
    final tab = controller.selectedTab;
    final month = controller.selectedMonth;
    final monthTitle = DateFormat('MMMM yyyy').format(month);
    final entries = controller.entriesForTab(tab);

    final totalSpent = controller.monthlySpentForTab(tab);
    final totalAdded = controller.monthlyIncomeForTab(tab);
    final budget = controller.monthlyBudget;

    // Category breakdown for expenses
    final Map<String, ({int count, double amount})> catTotals = {};
    for (final e in entries) {
      if (e.type == EntryType.expense) {
        final prev = catTotals[e.categoryName];
        catTotals[e.categoryName] = (
          count: (prev?.count ?? 0) + 1,
          amount: (prev?.amount ?? 0) + e.amount,
        );
      }
    }
    final sortedCats = catTotals.entries.toList()
      ..sort((a, b) => b.value.amount.compareTo(a.value.amount));

    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          // Header
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Register · Ledger Report',
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blueGrey900,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    '$monthTitle · ${tab.label} Account${tab == AccountType.all ? "s" : ""}',
                    style: const pw.TextStyle(
                      fontSize: 12,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
              pw.Text(
                'Generated ${DateFormat('d MMM yyyy').format(DateTime.now())}',
                style: const pw.TextStyle(
                  fontSize: 10,
                  color: PdfColors.grey600,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Divider(color: PdfColors.grey400),
          pw.SizedBox(height: 12),

          // Summary Boxes
          pw.Row(
            children: [
              _summaryBox(
                'Remaining (${tab.label})',
                controller.formatAmount(controller.balanceFor(tab)),
              ),
              pw.SizedBox(width: 10),
              _summaryBox(
                'Added ($monthTitle)',
                controller.formatAmount(totalAdded),
              ),
              pw.SizedBox(width: 10),
              _summaryBox(
                'Spent ($monthTitle)',
                controller.formatAmount(totalSpent),
              ),
              if (budget > 0) ...[
                pw.SizedBox(width: 10),
                _summaryBox(
                  'Monthly Budget',
                  controller.formatAmount(budget),
                ),
              ],
            ],
          ),
          pw.SizedBox(height: 14),

          // Account balances row
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                pw.Text(
                  'Cash: ${controller.formatAmount(controller.balanceFor(AccountType.cash))}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
                pw.Text(
                  'Card: ${controller.formatAmount(controller.balanceFor(AccountType.card))}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
                pw.Text(
                  'Savings: ${controller.formatAmount(controller.balanceFor(AccountType.savings))}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ],
            ),
          ),

          if (sortedCats.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            pw.Text(
              'Spending by Category',
              style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blueGrey800,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),
              cellStyle: const pw.TextStyle(fontSize: 10),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              headers: const ['Category', 'Entries', 'Total Spent', 'Share'],
              data: sortedCats.map((c) {
                final pct = totalSpent > 0
                    ? (c.value.amount / totalSpent * 100).toStringAsFixed(1)
                    : '0.0';
                return [
                  c.key,
                  '${c.value.count}',
                  controller.formatAmount(c.value.amount),
                  '$pct%',
                ];
              }).toList(),
            ),
          ],

          pw.SizedBox(height: 18),
          pw.Text(
            'Detailed Entries (${entries.length})',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blueGrey800,
            ),
          ),
          pw.SizedBox(height: 8),

          if (entries.isEmpty)
            pw.Text(
              'No entries recorded for this period.',
              style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey600),
            )
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 9.5,
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              headers: const [
                'Date & Time',
                'Type',
                'Category / Transfer',
                'Account',
                'Note',
                'Amount',
              ],
              data: entries.map((e) {
                final typeLabel = switch (e.type) {
                  EntryType.expense => 'Spent',
                  EntryType.income => 'Added',
                  EntryType.transfer => 'Transfer',
                };
                final sign = switch (e.type) {
                  EntryType.expense => '-',
                  EntryType.income => '+',
                  EntryType.transfer => '⇄',
                };
                return [
                  DateFormat('d MMM, h:mm a').format(e.timestamp),
                  typeLabel,
                  e.displayTitle(),
                  e.account.label,
                  e.note,
                  '$sign ${controller.formatAmount(e.amount)}',
                ];
              }).toList(),
            ),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final monthSlug = DateFormat('yyyy_MM').format(month);
    final file = File('${dir.path}/Register_Report_${tab.id}_$monthSlug.pdf');
    await file.writeAsBytes(await doc.save());

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'Register Report · $monthTitle (${tab.label})',
        text: 'Register ledger report for $monthTitle (${tab.label}).',
      ),
    );
  }

  static pw.Widget _summaryBox(String label, String value) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey300),
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label,
              style: const pw.TextStyle(
                fontSize: 8.5,
                color: PdfColors.grey700,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blueGrey900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
