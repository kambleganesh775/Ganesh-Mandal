import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../models/contribution_payment.dart';
import '../../models/contributor.dart';
import '../../models/expense.dart';
import '../config/app_constants.dart';
import 'formatters.dart';

/// Accountant-standard T-Format PDF generator for:
/// 1) Income & Expenditure Account (Profit & Loss)
/// 2) Balance Sheet (Liabilities & Funds vs Assets)
class FinancialReportsPdf {
  FinancialReportsPdf._();

  static const _wine = PdfColor.fromInt(0xFF692036);
  static const _good = PdfColor.fromInt(0xFF12694F);
  static const _bad = PdfColor.fromInt(0xFFA63C2A);
  static const _soft = PdfColor.fromInt(0xFFFFF7EE);
  static const _headerBg = PdfColor.fromInt(0xFFF3EAE1);
  static const _line = PdfColor.fromInt(0xFFCBBBA9);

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

    final contribMap = {for (final c in contributors) c.id: c};
    final incomeByCat = <String, int>{};
    for (final p in payments) {
      final cat = contribMap[p.contributorId]?.category ?? 'unclassified';
      incomeByCat[cat] = (incomeByCat[cat] ?? 0) + p.amount;
    }

    final expenseByCat = <String, int>{};
    for (final e in expenses) {
      expenseByCat[e.category] = (expenseByCat[e.category] ?? 0) + e.amount;
    }

    final totalIncome = payments.fold<int>(0, (s, p) => s + p.amount);
    final totalExpense = expenses.fold<int>(0, (s, e) => s + e.amount);
    final surplus = totalIncome - totalExpense;
    final grandTotal = totalIncome >= totalExpense ? totalIncome : totalExpense;

    final leftRows = <_TLine>[
      ...AppConstants.expenseCategories
          .where((c) => (expenseByCat[c.key] ?? 0) > 0)
          .map((c) => _TLine(
                isEnglish ? 'To ${c.label(isEnglish: true)}' : '${c.label(isEnglish: false)} खर्च',
                expenseByCat[c.key]!,
              )),
      if (surplus > 0)
        _TLine(
          isEnglish
              ? 'To Excess of Income over\nExpenditure (Net Surplus)'
              : 'निव्वळ शिल्लक / नफा\n(उत्पन्न खर्चापेक्षा जास्त)',
          surplus,
          highlightColor: _good,
          bold: true,
        ),
    ];

    final rightRows = <_TLine>[
      ...AppConstants.contributorCategories
          .where((c) => (incomeByCat[c.key] ?? 0) > 0)
          .map((c) => _TLine(
                isEnglish
                    ? 'By Contributions (${c.label(isEnglish: true)})'
                    : 'वर्गणी (${c.label(isEnglish: false)})',
                incomeByCat[c.key]!,
              )),
      if (surplus < 0)
        _TLine(
          isEnglish
              ? 'By Excess of Expenditure over\nIncome (Net Deficit)'
              : 'निव्वळ तूट / तोटा\n(खर्च उत्पन्नापेक्षा जास्त)',
          surplus.abs(),
          highlightColor: _bad,
          bold: true,
        ),
    ];

    final title = isEnglish
        ? 'INCOME & EXPENDITURE ACCOUNT (PROFIT & LOSS)'
        : 'उत्पन्न व खर्च खाते (नफा-तोटा पत्रक)';
    final subtitle = isEnglish
        ? 'For the period: $periodLabel  |  Festival Year: $seasonYear'
        : 'कालावधी: $periodLabel  |  उत्सव वर्ष: ${Formatters.seasonYearLabel(seasonYear, isEnglish: false)}';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(26),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            _letterhead(logo, title, subtitle, baseFont, boldFont, isEnglish),
            pw.SizedBox(height: 14),
            _tAccountTable(
              leftHeader: isEnglish ? 'Dr.   Expenditure (खर्च)' : 'खर्च बाजू (Dr.)',
              rightHeader: isEnglish ? 'Cr.   Income (जमा)' : 'उत्पन्न / जमा बाजू (Cr.)',
              amountHeader: isEnglish ? 'Amount (₹)' : 'रक्कम (₹)',
              leftRows: leftRows,
              rightRows: rightRows,
              leftTotal: grandTotal,
              rightTotal: grandTotal,
              baseFont: baseFont,
              boldFont: boldFont,
              isEnglish: isEnglish,
            ),
            pw.SizedBox(height: 14),
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: _soft,
                border: pw.Border.all(color: _line, width: 0.8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    isEnglish ? 'Summary of Account:' : 'हिशोबाचा सारांश:',
                    style: pw.TextStyle(font: boldFont, fontSize: 9.5, color: _wine),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        '${isEnglish ? 'Total Income' : 'एकूण जमा'}: ${Formatters.rupees(totalIncome)}',
                        style: pw.TextStyle(font: boldFont, fontSize: 9.5, color: _good),
                      ),
                      pw.Text(
                        '${isEnglish ? 'Total Expenditure' : 'एकूण खर्च'}: ${Formatters.rupees(totalExpense)}',
                        style: pw.TextStyle(font: boldFont, fontSize: 9.5, color: _bad),
                      ),
                      pw.Text(
                        '${surplus >= 0 ? (isEnglish ? 'Net Surplus' : 'निव्वळ शिल्लक') : (isEnglish ? 'Net Deficit' : 'निव्वळ तूट')}: ${Formatters.rupees(surplus.abs())}',
                        style: pw.TextStyle(
                          font: boldFont,
                          fontSize: 9.5,
                          color: surplus >= 0 ? _good : _bad,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.Spacer(),
            _signatures(baseFont, boldFont, isEnglish),
            pw.SizedBox(height: 10),
            _footer(baseFont, isEnglish),
          ],
        ),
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
    final totalAssets = cashBal + bankBal + upiBal + otherBal;
    final pendingReceivable = contributors.fold<int>(0, (s, c) => s + c.pendingAmount);

    final leftRows = <_TLine>[
      _TLine(isEnglish ? 'General / Mandal Fund' : 'मंडळ सामान्य निधी', 0, bold: true, isHeader: true),
      _TLine(
        isEnglish ? '   Opening Balance' : '   सुरुवातीची शिल्लक',
        openingBalance,
      ),
      _TLine(
        surplus >= 0
            ? (isEnglish ? '   Add: Net Surplus' : '   अधिक: चालू वर्षातील शिल्लक')
            : (isEnglish ? '   Less: Net Deficit' : '   वजा: चालू वर्षातील तूट'),
        surplus,
        highlightColor: surplus >= 0 ? _good : _bad,
      ),
      _TLine(
        isEnglish ? 'Closing Mandal Fund' : 'अखेरचा मंडळ निधी',
        totalFunds,
        bold: true,
        highlightColor: _wine,
      ),
    ];

    final rightRows = <_TLine>[
      _TLine(isEnglish ? 'Cash & Bank Balances' : 'रोख व बँक शिल्लक', 0, bold: true, isHeader: true),
      _TLine(isEnglish ? '   Cash in Hand' : '   हातातील रोख शिल्लक', cashBal),
      _TLine(isEnglish ? '   Bank Balance' : '   बँक खात्यातील शिल्लक', bankBal),
      _TLine(isEnglish ? '   UPI / Digital Balance' : '   UPI / डिजिटल शिल्लक', upiBal),
      if (otherBal != 0)
        _TLine(isEnglish ? '   Other / Unrecorded' : '   इतर / नोंद नाही', otherBal),
    ];

    final asOf = Formatters.shortDate(DateTime.now());
    final title = isEnglish ? 'BALANCE SHEET' : 'ताळेबंद पत्रक (BALANCE SHEET)';
    final subtitle = isEnglish
        ? 'As on $asOf  |  Festival Year: $seasonYear'
        : 'दिनांक $asOf रोजी  |  उत्सव वर्ष: ${Formatters.seasonYearLabel(seasonYear, isEnglish: false)}';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(26),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            _letterhead(logo, title, subtitle, baseFont, boldFont, isEnglish),
            pw.SizedBox(height: 14),
            _tAccountTable(
              leftHeader: isEnglish ? 'Funds & Liabilities' : 'निधी व देयता',
              rightHeader: isEnglish ? 'Assets & Balances' : 'मालमत्ता व शिल्लक',
              amountHeader: isEnglish ? 'Amount (₹)' : 'रक्कम (₹)',
              leftRows: leftRows,
              rightRows: rightRows,
              leftTotal: totalFunds,
              rightTotal: totalAssets,
              baseFont: baseFont,
              boldFont: boldFont,
              isEnglish: isEnglish,
            ),
            pw.SizedBox(height: 14),
            // Notes to Accounts (CA standard)
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: _soft,
                border: pw.Border.all(color: _line, width: 0.8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    isEnglish ? 'Notes to Accounts:' : 'हिशोबाच्या टीपा (Notes to Accounts):',
                    style: pw.TextStyle(font: boldFont, fontSize: 9.5, color: _wine),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    isEnglish
                        ? '1. Accounting Basis: Prepared on Cash Basis from live Mandal records.'
                        : '१. हिशोब पद्धत: हा ताळेबंद रोख पद्धतीवर (Cash Basis) आधारित आहे.',
                    style: pw.TextStyle(font: baseFont, fontSize: 8.8),
                  ),
                  pw.Text(
                    isEnglish
                        ? '2. Memo — Pending Contributions Receivable (not included in Assets): ${Formatters.rupees(pendingReceivable)}'
                        : '२. नोंद — बाकी येणे वर्गणी (अजून जमा नसल्यामुळे मालमत्तेत धरलेली नाही): ${Formatters.rupees(pendingReceivable)}',
                    style: pw.TextStyle(font: baseFont, fontSize: 8.8),
                  ),
                  pw.Text(
                    isEnglish
                        ? '3. Records Included: ${contributors.length} contributors, ${payments.length} receipts, ${expenses.length} expense vouchers.'
                        : '३. समाविष्ट नोंदी: ${contributors.length} वर्गणीदार, ${payments.length} भरणा पावत्या, ${expenses.length} खर्च नोंदी.',
                    style: pw.TextStyle(font: baseFont, fontSize: 8.8),
                  ),
                ],
              ),
            ),
            pw.Spacer(),
            _signatures(baseFont, boldFont, isEnglish),
            pw.SizedBox(height: 10),
            _footer(baseFont, isEnglish),
          ],
        ),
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

  static pw.Widget _letterhead(
    pw.MemoryImage? logo,
    String title,
    String subtitle,
    pw.Font baseFont,
    pw.Font boldFont,
    bool isEnglish,
  ) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: _wine, width: 3),
              bottom: pw.BorderSide(color: _wine, width: 1.5),
            ),
          ),
          child: pw.Row(
            children: [
              if (logo != null) ...[
                pw.ClipOval(child: pw.Image(logo, width: 52, height: 52, fit: pw.BoxFit.cover)),
                pw.SizedBox(width: 12),
              ],
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text(
                      isEnglish ? AppConstants.mandalNameEn.toUpperCase() : AppConstants.mandalNameMr,
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(font: boldFont, fontSize: 15, color: _wine),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      isEnglish
                          ? 'Est. ${AppConstants.mandalEstYear}  |  Reg. No. ${AppConstants.mandalRegEn}'
                          : 'स्थापना: १९८९  |  नोंदणी क्र. ${AppConstants.mandalRegMr} ठाणे',
                      style: pw.TextStyle(font: baseFont, fontSize: 9, color: PdfColors.brown800),
                    ),
                    pw.Text(
                      isEnglish
                          ? 'Chakkinaka, Poona Link Road, Tisgaon, Kalyan (E) 421306'
                          : 'चक्कीनाका, पुना लिंक रोड, तिसगांव, कल्याण (पूर्व) ४२१ ३०६',
                      style: pw.TextStyle(font: baseFont, fontSize: 8.5, color: PdfColors.grey700),
                    ),
                  ],
                ),
              ),
              if (logo != null) pw.SizedBox(width: 52),
            ],
          ),
        ),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 6),
          color: _wine,
          child: pw.Column(
            children: [
              pw.Text(
                title,
                style: pw.TextStyle(font: boldFont, fontSize: 11.5, color: PdfColors.white),
              ),
              pw.Text(
                subtitle,
                style: pw.TextStyle(font: baseFont, fontSize: 8.5, color: const PdfColor.fromInt(0xFFF3D29B)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _tAccountTable({
    required String leftHeader,
    required String rightHeader,
    required String amountHeader,
    required List<_TLine> leftRows,
    required List<_TLine> rightRows,
    required int leftTotal,
    required int rightTotal,
    required pw.Font baseFont,
    required pw.Font boldFont,
    required bool isEnglish,
  }) {
    final rowCount = leftRows.length > rightRows.length ? leftRows.length : rightRows.length;
    final safeRowCount = rowCount < 6 ? 6 : rowCount;

    pw.Widget cell(String text, {bool bold = false, pw.TextAlign align = pw.TextAlign.left, PdfColor? color, bool header = false}) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 6),
        child: pw.Text(
          text,
          textAlign: align,
          style: pw.TextStyle(
            font: (bold || header) ? boldFont : baseFont,
            fontSize: header ? 9.5 : 9.2,
            color: color ?? PdfColors.grey900,
          ),
        ),
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _line, width: 0.7),
      columnWidths: const {
        0: pw.FlexColumnWidth(2.6),
        1: pw.FlexColumnWidth(1.2),
        2: pw.FlexColumnWidth(2.6),
        3: pw.FlexColumnWidth(1.2),
      },
      children: [
        // Column Headers
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _headerBg),
          children: [
            cell(leftHeader, header: true, color: _wine),
            cell(amountHeader, header: true, align: pw.TextAlign.right, color: _wine),
            cell(rightHeader, header: true, color: _wine),
            cell(amountHeader, header: true, align: pw.TextAlign.right, color: _wine),
          ],
        ),
        // Body rows
        for (int i = 0; i < safeRowCount; i++)
          pw.TableRow(
            children: [
              i < leftRows.length
                  ? cell(leftRows[i].label, bold: leftRows[i].bold, color: leftRows[i].highlightColor)
                  : cell(' '),
              i < leftRows.length && !leftRows[i].isHeader
                  ? cell(
                      Formatters.rupees(leftRows[i].amount).replaceAll('₹', ''),
                      bold: leftRows[i].bold,
                      align: pw.TextAlign.right,
                      color: leftRows[i].highlightColor,
                    )
                  : cell(' '),
              i < rightRows.length
                  ? cell(rightRows[i].label, bold: rightRows[i].bold, color: rightRows[i].highlightColor)
                  : cell(' '),
              i < rightRows.length && !rightRows[i].isHeader
                  ? cell(
                      Formatters.rupees(rightRows[i].amount).replaceAll('₹', ''),
                      bold: rightRows[i].bold,
                      align: pw.TextAlign.right,
                      color: rightRows[i].highlightColor,
                    )
                  : cell(' '),
            ],
          ),
        // Grand Total Row (classic double-line style via thicker top/bottom border)
        pw.TableRow(
          decoration: const pw.BoxDecoration(
            color: _headerBg,
            border: pw.Border(
              top: pw.BorderSide(color: _wine, width: 1.5),
              bottom: pw.BorderSide(color: _wine, width: 2.0),
            ),
          ),
          children: [
            cell(isEnglish ? 'TOTAL' : 'एकूण', bold: true, color: _wine),
            cell(Formatters.rupees(leftTotal), bold: true, align: pw.TextAlign.right, color: _wine),
            cell(isEnglish ? 'TOTAL' : 'एकूण', bold: true, color: _wine),
            cell(Formatters.rupees(rightTotal), bold: true, align: pw.TextAlign.right, color: _wine),
          ],
        ),
      ],
    );
  }

  static pw.Widget _signatures(pw.Font baseFont, pw.Font boldFont, bool isEnglish) {
    pw.Widget sig(String label) => pw.Column(
          children: [
            pw.Container(width: 115, height: 0.8, color: PdfColors.grey700),
            pw.SizedBox(height: 4),
            pw.Text(label, style: pw.TextStyle(font: boldFont, fontSize: 9.5, color: PdfColors.grey900)),
            pw.Text(
              isEnglish ? AppConstants.mandalNameEn : 'गो. कृ. न. रहिवासी मंडळ',
              style: pw.TextStyle(font: baseFont, fontSize: 7.5, color: PdfColors.grey600),
            ),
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

  static pw.Widget _footer(pw.Font baseFont, bool isEnglish) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _line, width: 0.6)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            isEnglish
                ? 'Generated on ${Formatters.shortDate(DateTime.now())}  •  Computer Generated Statement'
                : 'तयार दिनांक: ${Formatters.shortDate(DateTime.now())}  •  संगणकीय हिशोब पत्रक',
            style: pw.TextStyle(font: baseFont, fontSize: 7.8, color: PdfColors.grey600),
          ),
          pw.Text(
            'Reg. No. ${AppConstants.mandalRegEn}',
            style: pw.TextStyle(font: baseFont, fontSize: 7.8, color: PdfColors.grey600),
          ),
        ],
      ),
    );
  }
}

class _TLine {
  const _TLine(
    this.label,
    this.amount, {
    this.bold = false,
    this.highlightColor,
    this.isHeader = false,
  });

  final String label;
  final int amount;
  final bool bold;
  final PdfColor? highlightColor;
  final bool isHeader;
}
