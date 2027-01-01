import 'package:flutter/material.dart';

import '../../core/config/app_constants.dart';
import '../../core/config/app_permissions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/error_formatter.dart';
import '../../core/utils/formatters.dart';
import '../../models/expense.dart';
import '../../state/app_controller.dart';
import '../../widgets/state_views.dart';
import '../tools/budget_screen.dart';
import 'expense_form_sheet.dart';

class ExpensesScreen extends StatelessWidget {
  const ExpensesScreen({super.key, required this.controller});

  final AppController controller;

  Future<void> _confirmDelete(BuildContext context, Expense expense) async {
    final l10n = controller.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.delete),
        content: Text(l10n.confirmDelete),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancel)),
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
      await controller.expenseService.delete(expense);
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
    final l10n = controller.l10n;

    return RefreshIndicator(
      onRefresh: controller.refreshSeasonData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            l10n.t('खर्च', 'Expenses'),
            style: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.ink),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.soft,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.line),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.t('एकूण खर्च', 'Total expenses'),
                        style: const TextStyle(
                            color: AppTheme.muted, fontSize: 13),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        Formatters.rupees(controller.totalSpent),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.bad,
                        ),
                      ),
                    ],
                  ),
                ),
                if (controller.hasPermission(AppPermissions.manageExpenses))
                  ElevatedButton.icon(
                    onPressed: () =>
                        ExpenseFormSheet.show(context, controller: controller),
                    style: ElevatedButton.styleFrom(
                        minimumSize: const Size(120, 44)),
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(l10n.t('खर्च जोडा', 'Add expense')),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.t('खर्चाची यादी', 'Expense entries'),
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              TextButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => BudgetScreen(controller: controller)),
                ),
                icon: const Icon(Icons.pie_chart_outline, size: 17),
                label: Text(l10n.t('अंदाजपत्रक', 'Budget')),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (controller.expenses.isEmpty)
            EmptyStateView(
              icon: Icons.receipt_long_outlined,
              message: l10n.t(
                  'अजून खर्च नोंदवलेला नाही.', 'No expenses recorded yet.'),
            )
          else
            ...controller.expenses.map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor:
                                    AppTheme.bad.withValues(alpha: 0.1),
                                child: const Icon(Icons.north_east,
                                    color: AppTheme.bad, size: 18),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      e.displayName(isEnglish: l10n.isEnglish),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15),
                                    ),
                                    Text(
                                      '${AppConstants.expenseCategoryLabel(e.category, isEnglish: l10n.isEnglish)} · ${e.expenseDate != null ? Formatters.shortDate(e.expenseDate) : l10n.t('दिनांक नाही', 'No date')} · ${AppConstants.paymentModeLabel(e.paymentMode, isEnglish: l10n.isEnglish)}',
                                      style: const TextStyle(
                                          color: AppTheme.muted, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '−${Formatters.rupees(e.amount)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.bad,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                          if (controller.hasPermission(AppPermissions.manageExpenses) ||
                              controller.hasPermission(AppPermissions.deleteRecords)) ...[
                            const SizedBox(height: 8),
                            const Divider(height: 1),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (controller.hasPermission(AppPermissions.manageExpenses))
                                  TextButton(
                                    onPressed: () => ExpenseFormSheet.show(
                                      context,
                                      controller: controller,
                                      existing: e,
                                    ),
                                    child: Text(l10n.edit),
                                  ),
                                if (controller.hasPermission(AppPermissions.deleteRecords))
                                  TextButton(
                                    onPressed: () => _confirmDelete(context, e),
                                    child: Text(l10n.delete,
                                        style:
                                            const TextStyle(color: AppTheme.bad)),
                                  ),
                              ],
                            ),
                          ],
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
