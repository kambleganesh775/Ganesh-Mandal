import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/config/app_constants.dart';
import '../../core/theme/app_theme.dart';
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
  late String _langMode; // 'mr', 'en', or 'both'
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _langMode = widget.controller.languageCode;
  }

  String _buildShareMessage() {
    final r = widget.receipt;
    final dateStr = Formatters.shortDate(r.paymentDate);
    final amountMr = Formatters.toDevanagariDigits(Formatters.rupees(r.amount));
    final amountEn = Formatters.rupees(r.amount);
    final modeMr = AppConstants.paymentModeLabel(r.paymentMode, isEnglish: false);
    final modeEn = AppConstants.paymentModeLabel(r.paymentMode, isEnglish: true);
    final yearMr = Formatters.seasonYearLabel(r.seasonYear, isEnglish: false);

    return switch (_langMode) {
      'en' => '''🙏 Dear ${r.payerNameEn},

Thank you for your generous contribution towards *${AppConstants.mandalNameEn}* (Ganeshotsav ${r.seasonYear})!

🧾 *Receipt No.:* ${r.receiptNumber}
💰 *Amount:* $amountEn
💳 *Mode:* $modeEn
📅 *Date:* $dateStr

Please find your official receipt PDF attached.
May Lord Ganesha bless you and your family with happiness, health, and prosperity.

*Ganpati Bappa Morya!* 🙏''',
      'both' => '''🙏 नमस्कार ${r.payerNameMr} (${r.payerNameEn}),

*${AppConstants.mandalNameMr}* (गणेशोत्सव $yearMr) करिता दिलेल्या बहुमूल्य वर्गणीबद्दल मनःपूर्वक धन्यवाद!

🧾 *पावती क्र. / Receipt No.:* ${r.receiptNumber}
💰 *रक्कम / Amount:* $amountEn
💳 *पद्धत / Mode:* $modeMr / $modeEn
📅 *दिनांक / Date:* $dateStr

आपली अधिकृत वर्गणी पावती (PDF) सोबत जोडली आहे.
*गणपती बाप्पा मोरया!* 🙏''',
      _ => '''🙏 नमस्कार ${r.payerNameMr},

*${AppConstants.mandalNameMr}* (गणेशोत्सव $yearMr) करिता आपण दिलेल्या बहुमूल्य वर्गणीबद्दल मनःपूर्वक धन्यवाद!

🧾 *पावती क्र.:* ${r.receiptNumber}
💰 *रक्कम:* $amountMr
💳 *भरणा पद्धत:* $modeMr
📅 *दिनांक:* $dateStr

आपली अधिकृत वर्गणी पावती (PDF) सोबत जोडली आहे.
श्री गणरायाच्या कृपेने आपणास व आपल्या परिवारास सुख, समृद्धी व उत्तम आरोग्य लाभो हीच सदिच्छा.

*गणपती बाप्पा मोरया!* 🙏''',
    };
  }

  Future<Uint8List> _renderReceiptPdf() async {
    try {
      final boundary = _receiptKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 3.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          return await ReceiptPdfGenerator.buildFromImage(byteData.buffer.asUint8List());
        }
      }
    } catch (_) {
      // Fallback to vector PDF if boundary capture fails
    }
    return ReceiptPdfGenerator.build(widget.receipt, mode: _langMode);
  }

  Future<void> _copyMessage() async {
    final l10n = widget.controller.l10n;
    await Clipboard.setData(ClipboardData(text: _buildShareMessage()));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.t(
              'संदेश कॉपी झाला! WhatsApp मध्ये Paste करा.',
              'Message copied! Paste it in WhatsApp.',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _sharePdf() async {
    final l10n = widget.controller.l10n;
    setState(() => _busy = true);
    try {
      final message = _buildShareMessage();
      // Android WhatsApp often ignores `text` when sharing PDFs, so auto-copy too!
      await Clipboard.setData(ClipboardData(text: message));

      final bytes = await _renderReceiptPdf();
      final dir = await getTemporaryDirectory();
      final revSuffix = widget.receipt.revision > 0 ? '-rev${widget.receipt.revision}' : '';
      final file = File('${dir.path}/${widget.receipt.receiptNumber}$revSuffix-$_langMode.pdf');
      await file.writeAsBytes(bytes);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 4),
            content: Text(
              l10n.t(
                'संदेश कॉपी झाला आहे! WhatsApp मध्ये PDF पाठवताना Paste करा.',
                'Message copied! Paste it into WhatsApp along with the PDF.',
              ),
            ),
          ),
        );
      }

      await Share.shareXFiles([XFile(file.path)], text: message);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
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
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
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

    final yearText = Formatters.seasonYearLabel(r.seasonYear, isEnglish: isEnglish);
    final payerText = _langMode == 'both'
        ? '${r.payerNameMr} (${r.payerNameEn})'
        : r.displayPayer(isEnglish: isEnglish);
    final wordsText = AmountWords.format(r.amount, isEnglish: isEnglish);
    final amountText = isEnglish
        ? '${Formatters.rupees(r.amount).replaceAll('₹', '')}/-'
        : '${Formatters.toDevanagariDigits(Formatters.rupees(r.amount).replaceAll('₹', ''))}/-';

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('पावती पूर्वदर्शन', 'Receipt preview'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<String>(
            segments: [
              const ButtonSegment(value: 'mr', label: Text('मराठी')),
              const ButtonSegment(value: 'en', label: Text('English')),
              ButtonSegment(value: 'both', label: Text(l10n.t('दोन्ही', 'Both'))),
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
            '${l10n.t('भरणा पद्धत', 'Payment mode')}: ${AppConstants.paymentModeLabel(r.paymentMode, isEnglish: isEnglish)}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.muted, fontSize: 12),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _busy ? null : _sharePdf,
            icon: const Icon(Icons.share_outlined),
            label: Text(l10n.t('PDF शेअर करा (संदेश आपोआप Copy)', 'Share PDF (auto-copies message)')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _copyMessage,
            icon: const Icon(Icons.copy_rounded),
            label: Text(l10n.t('WhatsApp संदेश कॉपी करा', 'Copy WhatsApp message')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy ? null : _printPdf,
            icon: const Icon(Icons.print_outlined),
            label: Text(l10n.t('PDF प्रिंट / सेव्ह', 'Print / Save PDF')),
          ),
        ],
      ),
    );
  }
}
