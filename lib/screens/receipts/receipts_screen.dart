import 'package:flutter/material.dart';

import '../../core/config/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../state/app_controller.dart';
import '../../widgets/state_views.dart';
import 'receipt_preview_screen.dart';

class ReceiptsScreen extends StatelessWidget {
  const ReceiptsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = controller.l10n;

    return RefreshIndicator(
      onRefresh: controller.refreshSeasonData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            l10n.t('वर्गणीच्या पावत्या', 'Contribution receipts'),
            style: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.ink),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.t(
              'प्रत्येक भरण्यासाठी स्वतंत्र पावती क्रमांक (MS-YYYY-0001).',
              'Each payment gets a unique sequential receipt number.',
            ),
            style: const TextStyle(color: AppTheme.muted, fontSize: 13),
          ),
          const SizedBox(height: 16),
          if (controller.receipts.isEmpty)
            EmptyStateView(
              icon: Icons.receipt_long_outlined,
              message: l10n.t(
                'अजून कोणतीही पावती तयार झालेली नाही.',
                'No receipts issued yet.',
              ),
            )
          else
            ...controller.receipts.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ReceiptPreviewScreen(
                            controller: controller,
                            receipt: r,
                          ),
                        ),
                      ),
                      leading: const CircleAvatar(
                        backgroundColor: AppTheme.soft,
                        child: Icon(Icons.receipt_long,
                            color: AppTheme.wine, size: 18),
                      ),
                      title: Text(
                        r.displayPayer(isEnglish: l10n.isEnglish),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${r.receiptNumber} · ${Formatters.shortDate(r.paymentDate)} · ${AppConstants.paymentModeLabel(r.paymentMode, isEnglish: l10n.isEnglish)}'
                        '${r.revision > 0 ? ' · Rev ${r.revision}' : ''}',
                        style: const TextStyle(
                            color: AppTheme.muted, fontSize: 12),
                      ),
                      trailing: Text(
                        Formatters.rupees(r.amount),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppTheme.good,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}
