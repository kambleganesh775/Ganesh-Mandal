import 'package:flutter/material.dart';

import '../../core/config/app_constants.dart';
import '../../core/config/app_permissions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/error_formatter.dart';
import '../../core/utils/formatters.dart';
import '../../state/app_controller.dart';
import '../../widgets/state_views.dart';
import '../receipts/receipt_preview_screen.dart';
import 'payment_form_sheet.dart';

class PaymentsListScreen extends StatelessWidget {
  const PaymentsListScreen({
    super.key,
    required this.controller,
    this.filterContributorId,
  });

  final AppController controller;
  final String? filterContributorId;

  Future<void> _confirmDelete(BuildContext context, dynamic payment) async {
    final l10n = controller.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.delete, style: const TextStyle(color: AppTheme.bad)),
        content: Text(
          l10n.t(
            'ही भरणा नोंद आणि तिची पावती कायमची काढायची आहे का? वर्गणीदाराची बाकी रक्कम आपोआप अपडेट होईल.',
            'Delete this payment entry and its receipt? The contributor pending balance will update automatically.',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.bad),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await controller.paymentService.deletePayment(payment);
      await controller.refreshSeasonData();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ErrorFormatter.friendly(e, isEnglish: l10n.isEnglish))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final l10n = controller.l10n;
        final items = filterContributorId == null
            ? controller.payments
            : controller.payments
                .where((p) => p.contributorId == filterContributorId)
                .toList();

        return Scaffold(
          appBar: AppBar(
              title: Text(l10n.t('भरण्याच्या नोंदी', 'Payment entries'))),
          body: SafeArea(
            top: false,
            child: items.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: EmptyStateView(
                      message: l10n.t(
                          'भरण्याची नोंद नाही.', 'No payment entries found.'),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final p = items[i];
                    final receipt = controller.receiptForPayment(p.id);
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                const CircleAvatar(
                                  backgroundColor: AppTheme.soft,
                                  child: Icon(Icons.payments_outlined,
                                      color: AppTheme.accent, size: 18),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.displayName(
                                            isEnglish: l10n.isEnglish),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700),
                                      ),
                                      Text(
                                        '${Formatters.shortDate(p.paymentDate)} · ${AppConstants.paymentModeLabel(p.paymentMode, isEnglish: l10n.isEnglish)}${receipt != null ? ' · ${receipt.receiptNumber}' : ''}',
                                        style: const TextStyle(
                                            color: AppTheme.muted,
                                            fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  Formatters.rupees(p.amount),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.good,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Divider(height: 1),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (controller.hasPermission(AppPermissions.recordPayments))
                                  TextButton(
                                    onPressed: () => PaymentFormSheet.show(
                                      context,
                                      controller: controller,
                                      editingPayment: p,
                                    ),
                                    child: Text(l10n.edit),
                                  ),
                                if (receipt != null && controller.hasPermission(AppPermissions.viewReceipts))
                                  TextButton(
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ReceiptPreviewScreen(
                                          controller: controller,
                                          receipt: receipt,
                                        ),
                                      ),
                                    ),
                                    child: Text(l10n.t('पावती', 'Receipt')),
                                  ),
                                if (controller.hasPermission(AppPermissions.deleteRecords))
                                  TextButton(
                                    onPressed: () => _confirmDelete(context, p),
                                    child: Text(l10n.delete, style: const TextStyle(color: AppTheme.bad)),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        );
      },
    );
  }
}
