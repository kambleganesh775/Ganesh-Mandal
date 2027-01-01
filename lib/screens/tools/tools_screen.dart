import 'package:flutter/material.dart';

import '../../core/config/app_permissions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/error_formatter.dart';
import '../../core/utils/formatters.dart';
import '../../state/app_controller.dart';
import '../contributions/payments_list_screen.dart';
import '../members/members_screen.dart';
import '../reports/reports_screen.dart';
import 'budget_screen.dart';
import 'dues_screen.dart';
import 'operations_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';
import 'upi_screen.dart';
import 'users_permissions_screen.dart';

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key, required this.controller});

  final AppController controller;

  Future<void> _editOpeningBalance(BuildContext context) async {
    final l10n = controller.l10n;
    final season = controller.activeSeason;
    if (season == null) return;
    final ctrl = TextEditingController(text: '${season.openingBalance}');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.t('सुरुवातीची शिल्लक बदला', 'Opening balance')),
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
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ErrorFormatter.friendly(e, isEnglish: l10n.isEnglish))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = controller.l10n;

    Widget section(String title, List<Widget> tiles) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.muted),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (int i = 0; i < tiles.length; i++) ...[
                    tiles[i],
                    if (i < tiles.length - 1) const Divider(height: 1),
                  ],
                ],
              ),
            ),
          ],
        );

    Widget navTile(IconData icon, String label, VoidCallback onTap) => ListTile(
          leading: CircleAvatar(
            radius: 18,
            backgroundColor: AppTheme.soft,
            child: Icon(icon, color: AppTheme.accent, size: 19),
          ),
          title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          trailing: const Icon(Icons.chevron_right, color: AppTheme.muted),
          onTap: onTap,
        );

    void push(Widget page) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => page));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          l10n.t('मंडळ साधने', 'Mandal tools'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.ink),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.search, color: AppTheme.accent),
            title: Text(
              l10n.t('नाव, पावती किंवा खर्च शोधा', 'Find a name, receipt or expense'),
              style: const TextStyle(color: AppTheme.muted),
            ),
            onTap: () => push(SearchScreen(controller: controller)),
          ),
        ),
        section(l10n.t('जमा व खर्च', 'Accounts'), [
          navTile(Icons.payments_outlined, l10n.t('भरणा नोंदी', 'Payment entries'),
              () => push(PaymentsListScreen(controller: controller))),
          navTile(Icons.schedule_outlined, l10n.t('बाकी वर्गणी', 'Pending contributions'),
              () => push(DuesScreen(controller: controller))),
          if (controller.hasPermission(AppPermissions.viewReports))
            navTile(Icons.bar_chart_rounded, l10n.t('आर्थिक अहवाल', 'Financial reports'),
                () => push(ReportsScreen(controller: controller))),
          if (controller.hasPermission(AppPermissions.manageBudgets))
            navTile(Icons.pie_chart_outline, l10n.t('अंदाजपत्रक', 'Budget'),
                () => push(BudgetScreen(controller: controller))),
          if (controller.hasPermission(AppPermissions.manageSettings))
            navTile(
              Icons.account_balance_wallet_outlined,
              '${l10n.t('सुरुवातीची शिल्लक', 'Opening balance')} (${Formatters.rupees(controller.openingBalance)})',
              () => _editOpeningBalance(context),
            ),
          navTile(Icons.qr_code_2_rounded, l10n.t('पेमेंट QR', 'UPI QR'),
              () => push(UpiScreen(controller: controller))),
        ]),
        section(l10n.t('उत्सवाचे नियोजन', 'Festival planning'), [
          navTile(Icons.groups_outlined, l10n.t('मंडळ सदस्य', 'Committee members'),
              () => push(MembersScreen(controller: controller))),
          if (controller.hasPermission(AppPermissions.manageOperations)) ...[
            navTile(Icons.event_outlined, l10n.t('कार्यक्रम', 'Events'),
                () => push(OperationsScreen(controller: controller, kind: OperationKind.events))),
            navTile(Icons.check_box_outlined, l10n.t('कामे', 'Tasks'),
                () => push(OperationsScreen(controller: controller, kind: OperationKind.tasks))),
            navTile(Icons.person_outline, l10n.t('कार्यकर्ते', 'Volunteers'),
                () => push(OperationsScreen(controller: controller, kind: OperationKind.volunteers))),
            navTile(Icons.inventory_2_outlined, l10n.t('साहित्य', 'Inventory'),
                () => push(OperationsScreen(controller: controller, kind: OperationKind.inventory))),
          ],
        ]),
        section(l10n.t('खाते आणि नोंदी', 'Account and records'), [
          if (controller.isAdmin)
            navTile(Icons.admin_panel_settings_outlined, l10n.t('Users आणि Permissions', 'Users & Permissions'),
                () => push(UsersPermissionsScreen(controller: controller))),
          navTile(Icons.settings_outlined, l10n.t('सेटिंग्ज', 'Settings'),
              () => push(SettingsScreen(controller: controller))),
        ]),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: () => controller.auth.signOut(),
          icon: const Icon(Icons.logout_rounded, color: AppTheme.bad),
          label: Text(l10n.logout, style: const TextStyle(color: AppTheme.bad)),
        ),
      ],
    );
  }
}
