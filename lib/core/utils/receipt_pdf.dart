import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../models/receipt_record.dart';
import '../config/app_constants.dart';
import 'amount_words.dart';
import 'formatters.dart';

/// Generates native PDF receipts rendered directly onto the official Mandal receipt template image.
class ReceiptPdfGenerator {
  ReceiptPdfGenerator._();

  // Exact template aspect ratio (1448 x 1086 -> 4:3 landscape)
  static const double _pageWidth = 724.0;
  static const double _pageHeight = 543.0;

  /// Builds a PDF directly from a Flutter-rendered PNG (100% perfect Devanagari shaping!).
  static Future<Uint8List> buildFromImage(Uint8List pngBytes) async {
    final doc = pw.Document();
    final image = pw.MemoryImage(pngBytes);
    doc.addPage(
      pw.Page(
        pageFormat: const PdfPageFormat(_pageWidth, _pageHeight, marginAll: 0),
        build: (_) => pw.Positioned.fill(
          child: pw.Image(image, fit: pw.BoxFit.fill),
        ),
      ),
    );
    return doc.save();
  }

  static Future<Uint8List> build(
    ReceiptRecord receipt, {
    required String mode, // 'mr', 'en', or 'hi'
  }) async {
    final doc = pw.Document();
    final isEnglish = mode == 'en';
    final isHindi = mode == 'hi';

    final templateData = await rootBundle.load(AppConstants.receiptTemplateAssetPath);
    final templateImage = pw.MemoryImage(templateData.buffer.asUint8List());

    final boldFont = await PdfGoogleFonts.notoSansDevanagariBold();

    final inkColor = const PdfColor.fromInt(0xFF1F1616);
    final crimsonColor = const PdfColor.fromInt(0xFF8B0A28);

    final yearText = Formatters.seasonYearLabel(receipt.seasonYear, isEnglish: isEnglish);
    final receiptNoText = receipt.receiptNumber;
    final dateText = Formatters.shortDate(receipt.paymentDate);
    final payerText = receipt.displayPayer(isEnglish: isEnglish);
    final wordsText = isHindi
        ? AmountWords.formatHindi(receipt.amount)
        : AmountWords.format(receipt.amount, isEnglish: isEnglish);
    final amountText = isEnglish
        ? '${Formatters.rupees(receipt.amount).replaceAll('₹', '')}/-'
        : '${Formatters.toDevanagariDigits(Formatters.rupees(receipt.amount).replaceAll('₹', ''))}/-';

    doc.addPage(
      pw.Page(
        pageFormat: const PdfPageFormat(_pageWidth, _pageHeight, marginAll: 0),
        build: (context) => pw.Stack(
          children: [
            pw.Positioned.fill(
              child: pw.Image(templateImage, fit: pw.BoxFit.fill),
            ),
            // Year (top crimson header, next to `वर्ष`)
            pw.Positioned(
              left: _pageWidth * 0.872,
              top: _pageHeight * 0.068,
              child: pw.Text(
                yearText,
                style: pw.TextStyle(
                  font: boldFont,
                  fontSize: 18,
                  color: PdfColors.white,
                ),
              ),
            ),
            // Receipt Number (next to `पावती क्र.`)
            pw.Positioned(
              left: _pageWidth * 0.215,
              top: _pageHeight * 0.463,
              child: pw.Text(
                receiptNoText,
                style: pw.TextStyle(
                  font: boldFont,
                  fontSize: 15,
                  color: crimsonColor,
                ),
              ),
            ),
            // Date (next to `दिनांक :`)
            pw.Positioned(
              left: _pageWidth * 0.768,
              top: _pageHeight * 0.463,
              child: pw.Text(
                dateText,
                style: pw.TextStyle(
                  font: boldFont,
                  fontSize: 15,
                  color: inkColor,
                ),
              ),
            ),
            // Donor Name (cleanly ABOVE line between `श्री / श्रीमती` and `यांचेकडून`)
            pw.Positioned(
              left: _pageWidth * 0.245,
              top: _pageHeight * 0.498,
              child: pw.SizedBox(
                width: _pageWidth * 0.560,
                child: pw.Text(
                  payerText,
                  maxLines: 1,
                  style: pw.TextStyle(
                    font: boldFont,
                    fontSize: 17,
                    color: inkColor,
                  ),
                ),
              ),
            ),
            // Amount in words (cleanly ABOVE line after `अक्षरी रुपये`)
            pw.Positioned(
              left: _pageWidth * 0.505,
              top: _pageHeight * 0.560,
              child: pw.SizedBox(
                width: _pageWidth * 0.415,
                child: pw.Text(
                  wordsText,
                  maxLines: 2,
                  style: pw.TextStyle(
                    font: boldFont,
                    fontSize: 13.5,
                    color: inkColor,
                  ),
                ),
              ),
            ),
            // Numeric Amount (inside the `रु.` box)
            pw.Positioned(
              left: _pageWidth * 0.165,
              top: _pageHeight * 0.752,
              child: pw.SizedBox(
                width: _pageWidth * 0.165,
                height: _pageHeight * 0.068,
                child: pw.Center(
                  child: pw.Text(
                    amountText,
                    style: pw.TextStyle(
                      font: boldFont,
                      fontSize: 21,
                      color: crimsonColor,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return doc.save();
  }
}
