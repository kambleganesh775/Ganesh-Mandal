import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/error_formatter.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../state/app_controller.dart';
import '../../widgets/state_views.dart';

class UpiScreen extends StatefulWidget {
  const UpiScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<UpiScreen> createState() => _UpiScreenState();
}

class _UpiScreenState extends State<UpiScreen> {
  final _amountCtrl = TextEditingController();

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _editUpiSettings() async {
    final l10n = widget.controller.l10n;
    final upiCtrl = TextEditingController(text: widget.controller.settings.upiId);
    final payeeCtrl = TextEditingController(text: widget.controller.settings.payeeName);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.t('UPI तपशील', 'UPI details')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: upiCtrl,
              decoration: InputDecoration(
                labelText: l10n.t('मंडळाचा UPI ID', 'Mandal UPI ID'),
                hintText: 'mandal@bank',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: payeeCtrl,
              decoration: InputDecoration(labelText: l10n.t('प्राप्तकर्त्याचे नाव', 'Payee name')),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.save)),
        ],
      ),
    );
    if (saved != true) return;

    if (!Validators.isValidUpiId(upiCtrl.text)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.t('योग्य UPI ID लिहा.', 'Enter a valid UPI ID.'))),
        );
      }
      return;
    }

    try {
      await widget.controller.toolsService.saveUpiSettings(
        upiId: upiCtrl.text,
        payeeName: payeeCtrl.text,
      );
      await widget.controller.refreshAll();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ErrorFormatter.friendly(e, isEnglish: l10n.isEnglish))));
      }
    }
  }

  Future<void> _openUpiApp(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.controller.l10n.t('UPI ॲप उघडता आले नाही.', 'No UPI app found.'))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final l10n = widget.controller.l10n;
        final settings = widget.controller.settings;
        final validUpi = Validators.isValidUpiId(settings.upiId);
        final amountText = _amountCtrl.text.trim();
        final uri = validUpi
            ? Formatters.buildUpiUri(
                upiId: settings.upiId,
                payeeName: settings.payeeName,
                amount: amountText.isNotEmpty ? amountText : null,
              )
            : '';

        return Scaffold(
          appBar: AppBar(title: Text(l10n.t('थेट UPI पेमेंट', 'Direct UPI payment'))),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
              TextField(
                controller: _amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: l10n.t('रक्कम ₹ (ऐच्छिक)', 'Amount ₹ (optional)')),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              if (!validUpi)
                EmptyStateView(
                  icon: Icons.qr_code_2_rounded,
                  message: l10n.t('प्रथम मंडळाचा UPI ID सेट करा.', 'Set the mandal UPI ID first.'),
                  actionLabel: l10n.t('UPI तपशील बदला', 'Edit UPI details'),
                  onAction: _editUpiSettings,
                )
              else ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        QrImageView(data: uri, version: QrVersions.auto, size: 220),
                        const SizedBox(height: 12),
                        Text(settings.upiId, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        Text(settings.payeeName, style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: () => _openUpiApp(uri),
                  icon: const Icon(Icons.open_in_new),
                  label: Text(l10n.t('UPI ॲप उघडा', 'Open UPI app')),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: _editUpiSettings,
                  child: Text(l10n.t('UPI तपशील बदला', 'Edit UPI details')),
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.t(
                    'पैसे मिळाल्याची खात्री करून वर्गणीची नोंद स्वतंत्रपणे करा.',
                    'Confirm payment received in your bank app, then record the contribution manually.',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                ),
              ],
            ],
          ),
          ),
        );
      },
    );
  }
}
