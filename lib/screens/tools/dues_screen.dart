import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../state/app_controller.dart';
import '../../widgets/state_views.dart';
import '../contributions/contributor_form_sheet.dart';
import '../contributions/payment_form_sheet.dart';

class DuesScreen extends StatelessWidget {
  const DuesScreen({super.key, required this.controller});

  final AppController controller;

  Future<void> _launchWhatsApp(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(controller.l10n
                  .t('WhatsApp उघडता आले नाही.', 'Unable to open WhatsApp.'))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final l10n = controller.l10n;
        final pendingList =
            controller.contributors.where((c) => c.pendingAmount > 0).toList();
        return Scaffold(
          appBar: AppBar(
              title: Text(l10n.t('बाकी वर्गणी', 'Pending contributions'))),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
              Text(
                '${l10n.t('एकूण बाकी', 'Total pending')}: ${Formatters.rupees(controller.totalPending)}',
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.bad),
              ),
              const SizedBox(height: 12),
              if (pendingList.isEmpty)
                EmptyStateView(
                  icon: Icons.check_circle_outline,
                  message: l10n.t('कोणाचीही वर्गणी बाकी नाही.',
                      'No pending contributions.'),
                )
              else
                ...pendingList.map((c) {
                  final waUrl = Formatters.buildWhatsAppReminderUrl(
                    phone: c.phone,
                    donorName: c.displayName(isEnglish: l10n.isEnglish),
                    mandalName: l10n.appName,
                    pendingAmount: c.pendingAmount,
                    isEnglish: l10n.isEnglish,
                  );
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        c.displayName(
                                            isEnglish: l10n.isEnglish),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15),
                                      ),
                                      Text(
                                        AppConstants.contributorCategoryLabel(
                                          c.category,
                                          isEnglish: l10n.isEnglish,
                                          customLabel: c.categoryCustom,
                                        ),
                                        style: const TextStyle(
                                            color: AppTheme.muted,
                                            fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  Formatters.rupees(c.pendingAmount),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.bad),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            const Divider(height: 1),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (waUrl.isNotEmpty)
                                  TextButton.icon(
                                    onPressed: () =>
                                        _launchWhatsApp(context, waUrl),
                                    icon: const Icon(Icons.chat_outlined,
                                        size: 16),
                                    label: Text(l10n.t(
                                        'WhatsApp स्मरण', 'WhatsApp reminder')),
                                  ),
                                TextButton(
                                  onPressed: () => ContributorFormSheet.show(
                                      context,
                                      controller: controller,
                                      existing: c),
                                  child: Text(l10n.t('संपर्क बदला', 'Edit')),
                                ),
                                TextButton(
                                  onPressed: () => PaymentFormSheet.show(
                                      context,
                                      controller: controller,
                                      preferredContributorId: c.id),
                                  child: Text(l10n.t('भरणा', 'Pay')),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
          ),
        );
      },
    );
  }
}
