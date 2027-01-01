import 'package:flutter/material.dart';

import '../../core/config/app_constants.dart';
import '../../core/config/app_permissions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/error_formatter.dart';
import '../../core/utils/formatters.dart';
import '../../state/app_controller.dart';
import '../../widgets/collection_summary_card.dart';
import '../../widgets/state_views.dart';
import 'contributor_form_sheet.dart';
import 'payment_form_sheet.dart';
import 'payments_list_screen.dart';

class ContributionsScreen extends StatefulWidget {
  const ContributionsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<ContributionsScreen> createState() => _ContributionsScreenState();
}

class _ContributionsScreenState extends State<ContributionsScreen> {
  String _categoryFilter = 'all';
  String _statusFilter = 'all'; // all, due, paid

  Future<void> _confirmDeleteContributor(BuildContext context, String id, String name) async {
    final l10n = widget.controller.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.delete, style: const TextStyle(color: AppTheme.bad)),
        content: Text(
          l10n.t(
            '"$name" आणि त्यांच्या सर्व भरणा नोंदी व पावत्या कायमच्या काढायच्या आहेत का?',
            'Delete "$name" along with all their payment entries and receipts?',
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
      await widget.controller.contributorService.delete(id);
      await widget.controller.refreshSeasonData();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ErrorFormatter.friendly(e, isEnglish: l10n.isEnglish))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final l10n = ctrl.l10n;
    final filtered = ctrl.contributors.where((c) {
      if (_categoryFilter != 'all' && c.category != _categoryFilter) return false;
      if (_statusFilter == 'due' && c.pendingAmount <= 0) return false;
      if (_statusFilter == 'paid' && !c.isFullyPaid) return false;
      return true;
    }).toList();

    final filteredPaid = filtered.fold<int>(0, (s, c) => s + c.paidAmount);
    final filteredPending = filtered.fold<int>(0, (s, c) => s + c.pendingAmount);

    return RefreshIndicator(
      onRefresh: ctrl.refreshSeasonData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.t('वर्गणी', 'Contributions'),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.ink),
              ),
              TextButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => PaymentsListScreen(controller: ctrl)),
                ),
                icon: const Icon(Icons.list_alt_rounded, size: 17),
                label: Text(l10n.t('भरणा नोंदी', 'Payments')),
              ),
            ],
          ),
          const SizedBox(height: 8),
          CollectionSummaryCard(
            collected: ctrl.totalCollected,
            target: ctrl.totalTarget,
            pending: ctrl.totalPending,
            l10n: l10n,
          ),
          const SizedBox(height: 12),
          if (ctrl.hasPermission(AppPermissions.recordPayments) ||
              ctrl.hasPermission(AppPermissions.manageContributors)) ...[
            Row(
              children: [
                if (ctrl.hasPermission(AppPermissions.recordPayments))
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: ctrl.totalPending > 0
                          ? () => PaymentFormSheet.show(context, controller: ctrl)
                          : null,
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.t('वर्गणी भरा', 'Add payment')),
                    ),
                  ),
                if (ctrl.hasPermission(AppPermissions.recordPayments) &&
                    ctrl.hasPermission(AppPermissions.manageContributors))
                  const SizedBox(width: 10),
                if (ctrl.hasPermission(AppPermissions.manageContributors))
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => ContributorFormSheet.show(context, controller: ctrl),
                      icon: const Icon(Icons.person_add_outlined, size: 18),
                      label: Text(l10n.t('वर्गणीदार जोडा', 'Add donor')),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          DropdownButtonFormField<String>(
            initialValue: _categoryFilter,
            decoration: InputDecoration(
              labelText: l10n.t('वर्गणीदाराचा प्रकार', 'Contributor category'),
            ),
            items: [
              DropdownMenuItem(value: 'all', child: Text(l10n.t('सर्व प्रकार', 'All categories'))),
              ...AppConstants.contributorCategories.map((c) => DropdownMenuItem(
                    value: c.key,
                    child: Text(c.label(isEnglish: l10n.isEnglish)),
                  )),
            ],
            onChanged: (v) => setState(() => _categoryFilter = v ?? 'all'),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text(l10n.all),
                selected: _statusFilter == 'all',
                onSelected: (_) => setState(() => _statusFilter = 'all'),
              ),
              ChoiceChip(
                label: Text(l10n.pending),
                selected: _statusFilter == 'due',
                onSelected: (_) => setState(() => _statusFilter = 'due'),
              ),
              ChoiceChip(
                label: Text(l10n.complete),
                selected: _statusFilter == 'paid',
                onSelected: (_) => setState(() => _statusFilter = 'paid'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${filtered.length} ${l10n.t('वर्गणीदार', 'contributors')} · '
            '${l10n.t('जमा', 'Paid')} ${Formatters.rupees(filteredPaid)} · '
            '${l10n.pending} ${Formatters.rupees(filteredPending)}',
            style: const TextStyle(fontSize: 12, color: AppTheme.muted, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          if (filtered.isEmpty)
            EmptyStateView(
              icon: Icons.people_outline,
              message: ctrl.contributors.isEmpty
                  ? l10n.t(
                      'सुरुवातीला वर्गणीदाराचे नाव आणि अपेक्षित रक्कम नोंदवा.',
                      'No contributors yet. Add a contributor to get started.',
                    )
                  : l10n.t('या निवडीनुसार नोंदी नाहीत.', 'No entries match these filters.'),
            )
          else
            ...filtered.map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: AppTheme.soft,
                                child: Text(
                                  Formatters.initialOf(c.displayName(isEnglish: l10n.isEnglish)),
                                  style: const TextStyle(
                                    color: AppTheme.accent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      c.displayName(isEnglish: l10n.isEnglish),
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                    ),
                                    Text(
                                      '${AppConstants.contributorCategoryLabel(c.category, isEnglish: l10n.isEnglish, customLabel: c.categoryCustom)} · ${l10n.t('जमा', 'Paid')} ${Formatters.rupees(c.paidAmount)}',
                                      style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                c.pendingAmount > 0
                                    ? '${Formatters.rupees(c.pendingAmount)} ${l10n.pending}'
                                    : l10n.complete,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: c.pendingAmount > 0 ? AppTheme.bad : AppTheme.good,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Divider(height: 1),
                          Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 2,
                            children: [
                              if (ctrl.hasPermission(AppPermissions.manageContributors))
                                TextButton(
                                  onPressed: () => ContributorFormSheet.show(
                                    context,
                                    controller: ctrl,
                                    existing: c,
                                  ),
                                  child: Text(l10n.t('माहिती बदला', 'Edit')),
                                ),
                              TextButton(
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => PaymentsListScreen(
                                      controller: ctrl,
                                      filterContributorId: c.id,
                                    ),
                                  ),
                                ),
                                child: Text(l10n.t('भरणे', 'Payments')),
                              ),
                              if (c.pendingAmount > 0 && ctrl.hasPermission(AppPermissions.recordPayments))
                                TextButton(
                                  onPressed: () => PaymentFormSheet.show(
                                    context,
                                    controller: ctrl,
                                    preferredContributorId: c.id,
                                  ),
                                  child: Text(l10n.t('नवीन भरणा', 'Pay')),
                                ),
                              if (ctrl.hasPermission(AppPermissions.deleteRecords))
                                TextButton(
                                  onPressed: () => _confirmDeleteContributor(
                                    context,
                                    c.id,
                                    c.displayName(isEnglish: l10n.isEnglish),
                                  ),
                                  child: Text(l10n.delete, style: const TextStyle(color: AppTheme.bad)),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}
