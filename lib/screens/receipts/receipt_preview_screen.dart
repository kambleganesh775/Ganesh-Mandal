import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/config/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/error_formatter.dart';
import '../../core/utils/amount_words.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/receipt_pdf.dart';
import '../../models/receipt_record.dart';
import '../../state/app_controller.dart';

class ReceiptPreviewScreen extends StatefulWidget {
  const ReceiptPreviewScreen({
    super.key,
    required this.controller,
    required this.receipt,
  });

  final AppController controller;
  final ReceiptRecord receipt;

  @override
  State<ReceiptPreviewScreen> createState() => _ReceiptPreviewScreenState();
}

class _ReceiptPreviewScreenState extends State<ReceiptPreviewScreen> {
  final GlobalKey _receiptKey = GlobalKey();
  late String _langMode; // 'mr', 'en', or 'hi'
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _langMode = widget.controller.languageCode;
  }

  String _hindiPaymentMode(String mode) {
    return switch (mode) {
      'cash' => 'नकद',
      'upi' => 'UPI',
      'bank' => 'बैंक',
      _ => 'दर्ज नहीं',
    };
  }

  String _buildShareMessage() {
    final r = widget.receipt;
    final dateStr = Formatters.shortDate(r.paymentDate);
    final amountMr = Formatters.toDevanagariDigits(Formatters.rupees(r.amount));
    final amountEn = Formatters.rupees(r.amount);
    final modeMr = AppConstants.paymentModeLabel(r.paymentMode, isEnglish: false);
    final modeEn = AppConstants.paymentModeLabel(r.paymentMode, isEnglish: true);
    final modeHi = _hindiPaymentMode(r.paymentMode);
    final yearMr = Formatters.seasonYearLabel(r.seasonYear, isEnglish: false);

    return switch (_langMode) {
      'en' => '''🙏 Dear ${r.payerNameEn},

Thank you for your generous contribution towards *${AppConstants.mandalNameEn}* (Ganeshotsav ${r.seasonYear})!

🧾 *Receipt No.:* ${r.receiptNumber}
💰 *Amount:* $amountEn
💳 *Mode:* $modeEn
📅 *Date:* $dateStr

Please find your official receipt attached.
May Lord Ganesha bless you and your family with happiness, health, and prosperity.

*Ganpati Bappa Morya!* 🙏''',
      'hi' => '''🙏 नमस्कार ${r.payerNameMr},

*${AppConstants.mandalNameMr}* (गणेशोत्सव $yearMr) के लिए आपके अमूल्य सहयोग हेतु हार्दिक धन्यवाद!

🧾 *रसीद क्र.:* ${r.receiptNumber}
💰 *राशि:* $amountMr
💳 *भुगतान माध्यम:* $modeHi
📅 *दिनांक:* $dateStr

आपकी आधिकारिक रसीद साथ में संलग्न है।
श्री गणपति बप्पा की कृपा से आपको और आपके परिवार को सुख, समृद्धि एवं उत्तम स्वास्थ्य प्राप्त हो, यही शुभकामना है।

*गणपति बप्पा मोरया!* 🙏''',
      _ => '''🙏 नमस्कार ${r.payerNameMr},

*${AppConstants.mandalNameMr}* (गणेशोत्सव $yearMr) करिता आपण दिलेल्या बहुमूल्य वर्गणीबद्दल मनःपूर्वक धन्यवाद!

🧾 *पावती क्र.:* ${r.receiptNumber}
💰 *रक्कम:* $amountMr
💳 *भरणा पद्धत:* $modeMr
📅 *दिनांक:* $dateStr

आपली अधिकृत वर्गणी पावती सोबत जोडली आहे.
श्री गणरायाच्या कृपेने आपणास व आपल्या परिवारास सुख, समृद्धी व उत्तम आरोग्य लाभो हीच सदिच्छा.

*गणपती बाप्पा मोरया!* 🙏''',
    };
  }

  Future<Uint8List?> _captureReceiptPng() async {
    final boundary = _receiptKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }

  Future<Uint8List> _renderReceiptPdf() async {
    try {
      final pngBytes = await _captureReceiptPng();
      if (pngBytes != null) {
        return await ReceiptPdfGenerator.buildFromImage(pngBytes);
      }
    } catch (_) {
      // Fallback to vector PDF if boundary capture fails
    }
    return ReceiptPdfGenerator.build(widget.receipt, mode: _langMode);
  }

  /// Shares the crisp receipt with the full Marathi/English message directly as WhatsApp caption.
  Future<void> _shareReceipt() async {
    setState(() => _busy = true);
    try {
      final message = _buildShareMessage();
      final pngBytes = await _captureReceiptPng();
      if (pngBytes == null) {
        throw StateError(
          widget.controller.l10n.t('पावती तयार करता आली नाही.', 'Could not capture receipt.'),
        );
      }
      final dir = await getTemporaryDirectory();
      final revSuffix = widget.receipt.revision > 0 ? '-rev${widget.receipt.revision}' : '';
      final file = File('${dir.path}/${widget.receipt.receiptNumber}$revSuffix-$_langMode.png');
      await file.writeAsBytes(pngBytes);

      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        text: message,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ErrorFormatter.friendly(e, isEnglish: widget.controller.l10n.isEnglish))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _printPdf() async {
    setState(() => _busy = true);
    try {
      final bytes = await _renderReceiptPdf();
      await Printing.layoutPdf(onLayout: (_) async => bytes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ErrorFormatter.friendly(e, isEnglish: widget.controller.l10n.isEnglish))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.controller.l10n;
    final r = widget.receipt;
    final isEnglish = _langMode == 'en';
    final isHindi = _langMode == 'hi';

    final yearText = Formatters.seasonYearLabel(r.seasonYear, isEnglish: isEnglish);
    final payerText = r.displayPayer(isEnglish: isEnglish);
    final wordsText = isHindi
        ? AmountWords.formatHindi(r.amount)
        : AmountWords.format(r.amount, isEnglish: isEnglish);
    final amountText = isEnglish
        ? '${Formatters.rupees(r.amount).replaceAll('₹', '')}/-'
        : '${Formatters.toDevanagariDigits(Formatters.rupees(r.amount).replaceAll('₹', ''))}/-';

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('पावती पूर्वदर्शन', 'Receipt preview'))),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'mr', label: Text('मराठी')),
              ButtonSegment(value: 'en', label: Text('English')),
              ButtonSegment(value: 'hi', label: Text('हिंदी')),
            ],
            selected: {_langMode},
            onSelectionChanged: (s) => setState(() => _langMode = s.first),
          ),
          const SizedBox(height: 16),
          // Live pixel-aligned preview wrapped in RepaintBoundary for 100% accurate Marathi PDF shaping
          Card(
            clipBehavior: Clip.antiAlias,
            child: RepaintBoundary(
              key: _receiptKey,
              child: AspectRatio(
              aspectRatio: 1448 / 1086,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final h = constraints.maxHeight;
                  final scale = w / 724.0;
                  const ink = Color(0xFF1F1616);
                  const crimson = Color(0xFF8B0A28);

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        AppConstants.receiptTemplateAssetPath,
                        fit: BoxFit.fill,
                      ),
                      // Year
                      Positioned(
                        left: w * 0.872,
                        top: h * 0.068,
                        child: Text(
                          yearText,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 18 * scale,
                          ),
                        ),
                      ),
                      // Receipt No
                      Positioned(
                        left: w * 0.215,
                        top: h * 0.463,
                        child: Text(
                          r.receiptNumber,
                          style: TextStyle(
                            color: crimson,
                            fontWeight: FontWeight.w800,
                            fontSize: 15 * scale,
                          ),
                        ),
                      ),
                      // Date
                      Positioned(
                        left: w * 0.768,
                        top: h * 0.463,
                        child: Text(
                          Formatters.shortDate(r.paymentDate),
                          style: TextStyle(
                            color: ink,
                            fontWeight: FontWeight.w800,
                            fontSize: 15 * scale,
                          ),
                        ),
                      ),
                      // Donor Name (cleanly ABOVE red line)
                      Positioned(
                        left: w * 0.245,
                        top: h * 0.498,
                        width: w * 0.550,
                        child: Text(
                          payerText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: ink,
                            fontWeight: FontWeight.w800,
                            fontSize: 17 * scale,
                          ),
                        ),
                      ),
                      // Amount in Words (cleanly ABOVE red line)
                      Positioned(
                        left: w * 0.505,
                        top: h * 0.560,
                        width: w * 0.405,
                        child: Text(
                          wordsText,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: ink,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5 * scale,
                          ),
                        ),
                      ),
                      // Numeric Amount Box
                      Positioned(
                        left: w * 0.165,
                        top: h * 0.752,
                        width: w * 0.165,
                        height: h * 0.068,
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              amountText,
                              style: TextStyle(
                                color: crimson,
                                fontWeight: FontWeight.w900,
                                fontSize: 21 * scale,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isHindi
                ? 'भुगतान माध्यम: ${_hindiPaymentMode(r.paymentMode)}'
                : '${l10n.t('भरणा पद्धत', 'Payment mode')}: ${AppConstants.paymentModeLabel(r.paymentMode, isEnglish: isEnglish)}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.muted, fontSize: 12),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _busy ? null : _shareReceipt,
            icon: const Icon(Icons.share_outlined),
            label: Text(l10n.t('पावती शेअर करा', 'Share Receipt')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy ? null : _printPdf,
            icon: const Icon(Icons.print_outlined),
            label: Text(l10n.t('PDF प्रिंट / सेव्ह', 'Print / Save PDF')),
          ),
        ],
      ),
      ),
    );
  }
}
