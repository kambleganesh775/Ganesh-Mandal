import 'package:flutter/material.dart';

import '../../core/config/app_constants.dart';
import '../../core/config/app_permissions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../state/app_controller.dart';
import '../../widgets/collection_summary_card.dart';
import '../../widgets/state_views.dart';
import '../contributions/contributor_form_sheet.dart';
import '../contributions/payment_form_sheet.dart';
import '../expenses/expense_form_sheet.dart';
import '../reports/reports_screen.dart';
import '../tools/dues_screen.dart';
import '../tools/upi_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onNavigateTab,
  });

  final AppController controller;
  final ValueChanged<int> onNavigateTab;

  Future<void> _editOpeningBalance(BuildContext context) async {
    final l10n = controller.l10n;
    final season = controller.activeSeason;
    if (season == null) return;
    final ctrl = TextEditingController(text: '${season.openingBalance}');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.t('सुरुवातीची शिल्लक बदला', 'Edit opening balance')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              decoration: InputDecoration(
                labelText: l10n.t('सुरुवातीची शिल्लक ₹', 'Opening balance ₹'),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.t(
                'एकूण शिल्लक = सुरुवातीची शिल्लक + जमा − खर्च',
                'Balance = Opening balance + Collected − Expenses',
              ),
              style: const TextStyle(fontSize: 12, color: AppTheme.muted),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.save)),
        ],
      ),
    );
    final newVal = int.tryParse(ctrl.text.trim());
    ctrl.dispose();
    if (ok != true || newVal == null) return;

    try {
      await controller.seasonsService.updateOpeningBalance(
        seasonId: season.id,
        openingBalance: newVal,
      );
      await controller.refreshAll();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = controller.l10n;
    final hasPending = controller.totalPending > 0;

    // Combine recent payments & expenses sorted by date descending
    final recentItems = <_ActivityItem>[
      ...controller.payments.map((p) => _ActivityItem(
            title: p.displayName(isEnglish: l10n.isEnglish),
            subtitle:
                '${l10n.t('वर्गणी', 'Contribution')} · ${AppConstants.paymentModeLabel(p.paymentMode, isEnglish: l10n.isEnglish)} · ${Formatters.shortDate(p.paymentDate)}',
            amount: p.amount,
            isIncoming: true,
            sortDate: p.createdAt ?? p.paymentDate,
          )),
      ...controller.expenses.map((e) => _ActivityItem(
            title: e.displayName(isEnglish: l10n.isEnglish),
            subtitle:
                '${l10n.t('खर्च', 'Expense')} · ${AppConstants.paymentModeLabel(e.paymentMode, isEnglish: l10n.isEnglish)}${e.expenseDate != null ? ' · ${Formatters.shortDate(e.expenseDate)}' : ''}',
            amount: e.amount,
            isIncoming: false,
            sortDate: e.createdAt ?? e.expenseDate ?? DateTime(2000),
          )),
    ]..sort((a, b) => b.sortDate.compareTo(a.sortDate));

    final topRecent = recentItems.take(6).toList();

    return RefreshIndicator(
      onRefresh: controller.refreshSeasonData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (controller.errorMessage != null) ...[
            ErrorStateView(
              message: controller.errorMessage!,
              retryLabel: l10n.retry,
              onRetry: controller.refreshSeasonData,
            ),
            const SizedBox(height: 12),
          ],
          CollectionSummaryCard(
            collected: controller.totalCollected,
            target: controller.totalTarget,
            pending: controller.totalPending,
            l10n: l10n,
            onPendingTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DuesScreen(controller: controller)),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: l10n.t('एकूण खर्च', 'Total expenses'),
                  value: Formatters.rupees(controller.totalSpent),
                  icon: Icons.north_east_rounded,
                  color: AppTheme.bad,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatTile(
                  label: l10n.t('शिल्लक', 'Balance'),
                  value: Formatters.rupees(controller.currentBalance),
                  icon: Icons.account_balance_wallet_outlined,
                  color: controller.currentBalance >= 0 ? AppTheme.good : AppTheme.bad,
                  onTap: controller.hasPermission(AppPermissions.manageSettings)
                      ? () => _editOpeningBalance(context)
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            l10n.t('झटपट पर्याय', 'Quick actions'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.ink),
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.35,
            children: [
              _QuickActionCard(
                label: hasPending
                    ? l10n.t('वर्गणी भरा', 'Record payment')
                    : l10n.t('वर्गणीदार जोडा', 'Add contributor'),
                icon: hasPending ? Icons.payments_outlined : Icons.person_add_alt_1_outlined,
                tint: AppTheme.accent,
                onTap: () {
                  if (hasPending) {
                    PaymentFormSheet.show(context, controller: controller);
                  } else {
                    ContributorFormSheet.show(context, controller: controller);
                  }
                },
              ),
              _QuickActionCard(
                label: l10n.t('खर्च नोंदवा', 'Add expense'),
                icon: Icons.receipt_outlined,
                tint: AppTheme.bad,
                onTap: () => ExpenseFormSheet.show(context, controller: controller),
              ),
              _QuickActionCard(
                label: l10n.navReceipts,
                icon: Icons.description_outlined,
                tint: AppTheme.wine,
                onTap: () => onNavigateTab(3),
              ),
              _QuickActionCard(
                label: l10n.t('बाकी वर्गणी', 'Pending dues'),
                icon: Icons.schedule_rounded,
                tint: const Color(0xFFB4690E),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => DuesScreen(controller: controller)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => UpiScreen(controller: controller)),
            ),
            icon: const Icon(Icons.qr_code_2_rounded, color: AppTheme.accent),
            label: Text(l10n.t('थेट UPI पेमेंट', 'Direct UPI payment')),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.t('अलीकडील व्यवहार', 'Recent activity'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.ink),
              ),
              TextButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ReportsScreen(controller: controller)),
                ),
                icon: const Icon(Icons.bar_chart_rounded, size: 17),
                label: Text(l10n.navReports),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (topRecent.isEmpty)
            EmptyStateView(
              icon: Icons.history_rounded,
              message: l10n.t(
                'अजून कोणताही व्यवहार नोंदवलेला नाही.',
                'No transactions recorded yet.',
              ),
            )
          else
            Card(
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: topRecent.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final item = topRecent[i];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: (item.isIncoming ? AppTheme.good : AppTheme.bad)
                          .withValues(alpha: 0.12),
                      child: Icon(
                        item.isIncoming ? Icons.south_west_rounded : Icons.north_east_rounded,
                        size: 18,
                        color: item.isIncoming ? AppTheme.good : AppTheme.bad,
                      ),
                    ),
                    title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: Text(item.subtitle, style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                    trailing: Text(
                      '${item.isIncoming ? '+' : '−'}${Formatters.rupees(item.amount)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: item.isIncoming ? AppTheme.good : AppTheme.bad,
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _ActivityItem {
  const _ActivityItem({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.isIncoming,
    required this.sortDate,
  });

  final String title;
  final String subtitle;
  final int amount;
  final bool isIncoming;
  final DateTime sortDate;
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 16, color: color),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                    ),
                  ),
                  if (onTap != null)
                    const Icon(Icons.edit_outlined, size: 14, color: AppTheme.muted),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.label,
    required this.icon,
    required this.tint,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: tint.withValues(alpha: 0.12),
                child: Icon(icon, size: 19, color: tint),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
