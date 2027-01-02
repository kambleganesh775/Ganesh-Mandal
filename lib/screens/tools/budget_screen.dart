import 'package:flutter/material.dart';

import '../../core/config/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/error_formatter.dart';
import '../../core/utils/formatters.dart';
import '../../state/app_controller.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key, required this.controller});

  final AppController controller;

  Future<void> _editBudget(BuildContext context, String categoryKey,
      String label, int current) async {
    final l10n = controller.l10n;
    final seasonId = controller.activeSeason?.id;
    if (seasonId == null) return;
    final ctrl = TextEditingController(text: '$current');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$label ${l10n.t('अंदाज', 'budget')}'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
              labelText: l10n.t('अंदाजित रक्कम ₹', 'Planned amount ₹')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancel)),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.save)),
        ],
      ),
    );
    if (ok != true) return;
    final amount = int.tryParse(ctrl.text.trim());
    if (amount == null || amount < 0) return;

    try {
      await controller.toolsService.upsertBudget(
        seasonId: seasonId,
        category: categoryKey,
        plannedAmount: amount,
      );
      await controller.refreshSeasonData();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(ErrorFormatter.friendly(e, isEnglish: l10n.isEnglish))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final l10n = controller.l10n;
        return Scaffold(
          appBar: AppBar(title: Text(l10n.t('अंदाजपत्रक', 'Budget'))),
          body: SafeArea(
            top: false,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              itemCount: AppConstants.expenseCategories.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final cat = AppConstants.expenseCategories[i];
              final label = cat.label(isEnglish: l10n.isEnglish);
              final planned = controller.budgets
                      .where((b) => b.category == cat.key)
                      .firstOrNull
                      ?.plannedAmount ??
                  0;
              final actual = controller.expenses
                  .where((e) => e.category == cat.key)
                  .fold<int>(0, (s, e) => s + e.amount);
              final remaining = planned - actual;
              final ratio =
                  planned > 0 ? (actual / planned).clamp(0.0, 1.0) : 0.0;

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(label,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                          TextButton(
                            onPressed: () =>
                                _editBudget(context, cat.key, label, planned),
                            child: Text(l10n.t('अंदाज बदला', 'Edit budget')),
                          ),
                        ],
                      ),
                      Text(
                        '${l10n.t('अंदाज', 'Planned')} ${Formatters.rupees(planned)} · '
                        '${l10n.t('खर्च', 'Spent')} ${Formatters.rupees(actual)}',
                        style: const TextStyle(
                            color: AppTheme.muted, fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: ratio,
                        minHeight: 7,
                        borderRadius: BorderRadius.circular(6),
                        color: remaining >= 0 ? AppTheme.good : AppTheme.bad,
                        backgroundColor: AppTheme.soft,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${l10n.t('उरले', 'Remaining')}: ${Formatters.rupees(remaining)}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: remaining >= 0 ? AppTheme.good : AppTheme.bad,
                        ),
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
