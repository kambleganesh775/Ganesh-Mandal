import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../models/contribution_payment.dart';
import '../../models/contributor.dart';
import '../../models/expense.dart';
import '../config/app_constants.dart';
import 'formatters.dart';

/// Generates live, official PDF Profit & Loss (Income & Expenditure) and Balance Sheet reports.
class FinancialReportsPdf {
  FinancialReportsPdf._();

  static const _wine = PdfColor.fromInt(0xFF692036);
  static const _accent = PdfColor.fromInt(0xFFB7460B);
  static const _good = PdfColor.fromInt(0xFF12694F);
  static const _bad = PdfColor.fromInt(0xFFA63C2A);
  static const _soft = PdfColor.fromInt(0xFFFFF0E0);
  static const _line = PdfColor.fromInt(0xFFEAE0D8);

  static Future<Uint8List> buildProfitAndLoss({
    required int seasonYear,
    required String periodLabel,
    required List<Contributor> contributors,
    required List<ContributionPayment> payments,
    required List<Expense> expenses,
    required bool isEnglish,
  }) async {
    final doc = pw.Document();
    final baseFont = await PdfGoogleFonts.notoSansDevanagariRegular();
    final boldFont = await PdfGoogleFonts.notoSansDevanagariBold();
    final logo = await _loadLogo();

    // Group payments by contributor category
    final contribMap = {for (final c in contributors) c.id: c};
    final incomeByCat = <String, int>{};
    for (final p in payments) {
      final cat = contribMap[p.contributorId]?.category ?? 'unclassified';
      incomeByCat[cat] = (incomeByCat[cat] ?? 0) + p.amount;
    }

    // Group expenses by category
    final expenseByCat = <String, int>{};
    for (final e in expenses) {
      expenseByCat[e.category] = (expenseByCat[e.category] ?? 0) + e.amount;
    }

    final totalIncome = payments.fold<int>(0, (s, p) => s + p.amount);
    final totalExpense = expenses.fold<int>(0, (s, e) => s + e.amount);
    final netSurplus = totalIncome - totalExpense;

    final title = isEnglish
        ? 'Profit & Loss (Income & Expenditure)'
        : 'नफा व तोटा पत्रक (जमा-खर्च)';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (_) => [
          _header(logo, title, '$periodLabel  •  ${Formatters.seasonYearLabel(seasonYear, isEnglish: isEnglish)}', baseFont, boldFont, isEnglish),
          pw.SizedBox(height: 16),
          // Income table
          _sectionTitle(isEnglish ? 'INCOME (Contributions)' : 'जमा (वर्गणी उत्पन्न)', boldFont, _good),
          _kvTable(
            rows: AppConstants.contributorCategories
                .where((c) => (incomeByCat[c.key] ?? 0) > 0)
                .map((c) => [c.label(isEnglish: isEnglish), Formatters.rupees(incomeByCat[c.key]!)])
                .toList(),
            emptyText: isEnglish ? 'No income recorded' : 'कोणतीही जमा नोंद नाही',
            totalLabel: isEnglish ? 'Total Income' : 'एकूण जमा',
            totalValue: Formatters.rupees(totalIncome),
            totalColor: _good,
            baseFont: baseFont,
            boldFont: boldFont,
          ),
          pw.SizedBox(height: 16),
          // Expense table
          _sectionTitle(isEnglish ? 'EXPENSES' : 'खर्च', boldFont, _bad),
          _kvTable(
            rows: AppConstants.expenseCategories
                .where((c) => (expenseByCat[c.key] ?? 0) > 0)
                .map((c) => [c.label(isEnglish: isEnglish), Formatters.rupees(expenseByCat[c.key]!)])
                .toList(),
            emptyText: isEnglish ? 'No expenses recorded' : 'कोणताही खर्च नोंद नाही',
            totalLabel: isEnglish ? 'Total Expenses' : 'एकूण खर्च',
            totalValue: Formatters.rupees(totalExpense),
            totalColor: _bad,
            baseFont: baseFont,
            boldFont: boldFont,
          ),
          pw.SizedBox(height: 18),
          // Net surplus / deficit highlight
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: pw.BoxDecoration(
              color: _soft,
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: netSurplus >= 0 ? _good : _bad, width: 1.5),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  netSurplus >= 0
                      ? (isEnglish ? 'Net Profit / Surplus' : 'निव्वळ नफा / शिल्लक')
                      : (isEnglish ? 'Net Loss / Deficit' : 'निव्वळ तोटा / तूट'),
                  style: pw.TextStyle(font: boldFont, fontSize: 13, color: netSurplus >= 0 ? _good : _bad),
                ),
                pw.Text(
                  Formatters.rupees(netSurplus),
                  style: pw.TextStyle(font: boldFont, fontSize: 15, color: netSurplus >= 0 ? _good : _bad),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 28),
          _signatures(baseFont, boldFont, isEnglish),
        ],
      ),
    );

    return doc.save();
  }

  static Future<Uint8List> buildBalanceSheet({
    required int seasonYear,
    required int openingBalance,
    required List<Contributor> contributors,
    required List<ContributionPayment> payments,
    required List<Expense> expenses,
    required bool isEnglish,
  }) async {
    final doc = pw.Document();
    final baseFont = await PdfGoogleFonts.notoSansDevanagariRegular();
    final boldFont = await PdfGoogleFonts.notoSansDevanagariBold();
    final logo = await _loadLogo();

    final totalIncome = payments.fold<int>(0, (s, p) => s + p.amount);
    final totalExpense = expenses.fold<int>(0, (s, e) => s + e.amount);
    final surplus = totalIncome - totalExpense;
    final totalFunds = openingBalance + surplus;

    int netForMode(String mode) {
      final mIn = payments.where((p) => p.paymentMode == mode).fold<int>(0, (s, p) => s + p.amount);
      final mOut = expenses.where((e) => e.paymentMode == mode).fold<int>(0, (s, e) => s + e.amount);
      return mIn - mOut;
    }

    final cashBal = openingBalance + netForMode('cash');
    final bankBal = netForMode('bank');
    final upiBal = netForMode('upi');
    final otherBal = netForMode('unknown');
    final pendingReceivable = contributors.fold<int>(0, (s, c) => s + c.pendingAmount);

    final title = isEnglish ? 'Balance Sheet' : 'ताळेबंद पत्रक (Balance Sheet)';
    final asOf = '${isEnglish ? 'As of' : 'दिनांक'}: ${Formatters.shortDate(DateTime.now())}';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (_) => [
          _header(logo, title, '$asOf  •  ${Formatters.seasonYearLabel(seasonYear, isEnglish: isEnglish)}', baseFont, boldFont, isEnglish),
          pw.SizedBox(height: 18),
          _sectionTitle(isEnglish ? 'LIABILITIES & FUNDS' : 'देयता व निधी', boldFont, _wine),
          _kvTable(
            rows: [
              [
                isEnglish ? 'Opening Balance (Mandal Fund)' : 'सुरुवातीची शिल्लक (मंडळ निधी)',
                Formatters.rupees(openingBalance),
              ],
              [
                surplus >= 0
                    ? (isEnglish ? 'Add: Current Year Surplus' : 'अधिक: चालू वर्षातील शिल्लक')
                    : (isEnglish ? 'Less: Current Year Deficit' : 'वजा: चालू वर्षातील तूट'),
                Formatters.rupees(surplus),
              ],
            ],
            emptyText: '-',
            totalLabel: isEnglish ? 'Total Funds & Liabilities' : 'एकूण निधी व देयता',
            totalValue: Formatters.rupees(totalFunds),
            totalColor: _wine,
            baseFont: baseFont,
            boldFont: boldFont,
          ),
          pw.SizedBox(height: 18),
          _sectionTitle(isEnglish ? 'ASSETS (Closing Balances)' : 'मालमत्ता व शिल्लक', boldFont, _accent),
          _kvTable(
            rows: [
              [isEnglish ? 'Cash in Hand (incl. Opening)' : 'हातातील रोख शिल्लक', Formatters.rupees(cashBal)],
              [isEnglish ? 'UPI Balance' : 'UPI शिल्लक', Formatters.rupees(upiBal)],
              [isEnglish ? 'Bank Balance' : 'बँक शिल्लक', Formatters.rupees(bankBal)],
              if (otherBal != 0)
                [isEnglish ? 'Other / Unrecorded Mode' : 'इतर / नोंद नाही', Formatters.rupees(otherBal)],
            ],
            emptyText: '-',
            totalLabel: isEnglish ? 'Total Assets' : 'एकूण मालमत्ता',
            totalValue: Formatters.rupees(cashBal + upiBal + bankBal + otherBal),
            totalColor: _accent,
            baseFont: baseFont,
            boldFont: boldFont,
          ),
          pw.SizedBox(height: 14),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: _soft,
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: _line),
            ),
            child: pw.Text(
              isEnglish
                  ? 'Note: Pending contributions receivable (not yet received in cash basis): ${Formatters.rupees(pendingReceivable)}'
                  : 'टीप: बाकी येणे वर्गणी (जमा झाल्यावर शिल्लकेत समाविष्ट होईल): ${Formatters.rupees(pendingReceivable)}',
              style: pw.TextStyle(font: baseFont, fontSize: 10, color: PdfColors.brown800),
            ),
          ),
          pw.SizedBox(height: 28),
          _signatures(baseFont, boldFont, isEnglish),
        ],
      ),
    );

    return doc.save();
  }

  static Future<pw.MemoryImage?> _loadLogo() async {
    try {
      final data = await rootBundle.load(AppConstants.logoAssetPath);
      return pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  static pw.Widget _header(
    pw.MemoryImage? logo,
    String title,
    String subtitle,
    pw.Font baseFont,
    pw.Font boldFont,
    bool isEnglish,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: _wine,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        children: [
          if (logo != null) ...[
            pw.ClipOval(child: pw.Image(logo, width: 48, height: 48, fit: pw.BoxFit.cover)),
            pw.SizedBox(width: 12),
          ],
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  isEnglish ? AppConstants.mandalNameEn : AppConstants.mandalNameMr,
                  style: pw.TextStyle(font: boldFont, fontSize: 14, color: PdfColors.white),
                ),
                pw.Text(
                  isEnglish
                      ? 'Est. ${AppConstants.mandalEstYear}  •  Reg. No. ${AppConstants.mandalRegEn}'
                      : 'स्थापना: १९८९  •  रजि. क्र. ${AppConstants.mandalRegMr}',
                  style: pw.TextStyle(font: baseFont, fontSize: 9.5, color: PdfColors.grey200),
                ),
                pw.SizedBox(height: 4),
                pw.Text(title, style: pw.TextStyle(font: boldFont, fontSize: 12, color: const PdfColor.fromInt(0xFFE3B36C))),
                pw.Text(subtitle, style: pw.TextStyle(font: baseFont, fontSize: 9.5, color: PdfColors.white)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _sectionTitle(String text, pw.Font boldFont, PdfColor color) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Text(text, style: pw.TextStyle(font: boldFont, fontSize: 12, color: color)),
    );
  }

  static pw.Widget _kvTable({
    required List<List<String>> rows,
    required String emptyText,
    required String totalLabel,
    required String totalValue,
    required PdfColor totalColor,
    required pw.Font baseFont,
    required pw.Font boldFont,
  }) {
    return pw.Table(
      border: pw.TableBorder.all(color: _line, width: 0.7),
      columnWidths: const {
        0: pw.FlexColumnWidth(3),
        1: pw.FlexColumnWidth(1.3),
      },
      children: [
        if (rows.isEmpty)
          pw.TableRow(
            children: [
              pw.Padding(
                padding: const pw.EdgeInsets.all(8),
                child: pw.Text(emptyText, style: pw.TextStyle(font: baseFont, fontSize: 10.5, color: PdfColors.grey600)),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(8),
                child: pw.Text('-', textAlign: pw.TextAlign.right, style: pw.TextStyle(font: baseFont, fontSize: 10.5)),
              ),
            ],
          ),
        ...rows.map((r) => pw.TableRow(
              children: [
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  child: pw.Text(r[0], style: pw.TextStyle(font: baseFont, fontSize: 10.5)),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  child: pw.Text(r[1], textAlign: pw.TextAlign.right, style: pw.TextStyle(font: boldFont, fontSize: 10.5)),
                ),
              ],
            )),
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _soft),
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: pw.Text(totalLabel, style: pw.TextStyle(font: boldFont, fontSize: 11, color: totalColor)),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: pw.Text(
                totalValue,
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(font: boldFont, fontSize: 11.5, color: totalColor),
              ),
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _signatures(pw.Font baseFont, pw.Font boldFont, bool isEnglish) {
    pw.Widget sig(String label) => pw.Column(
          children: [
            pw.Container(width: 110, height: 1, color: PdfColors.grey700),
            pw.SizedBox(height: 4),
            pw.Text(label, style: pw.TextStyle(font: boldFont, fontSize: 10, color: PdfColors.grey800)),
          ],
        );

    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
      children: [
        sig(isEnglish ? 'President' : 'अध्यक्ष'),
        sig(isEnglish ? 'Secretary' : 'सचिव'),
        sig(isEnglish ? 'Treasurer' : 'खजिनदार'),
      ],
    );
  }
}
