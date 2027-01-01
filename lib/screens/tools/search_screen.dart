import 'package:flutter/material.dart';

import '../../core/config/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../state/app_controller.dart';
import '../../widgets/state_views.dart';
import '../contributions/contributor_form_sheet.dart';
import '../expenses/expense_form_sheet.dart';
import '../receipts/receipt_preview_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _queryCtrl = TextEditingController();
  String _kind = 'all';

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final l10n = ctrl.l10n;
    final q = _queryCtrl.text.trim().toLowerCase();

    bool matches(Iterable<String> fields) =>
        q.isNotEmpty && fields.any((f) => f.toLowerCase().contains(q));

    final results = <Widget>[];
    if (q.isNotEmpty) {
      if (_kind == 'all' || _kind == 'people') {
        for (final c in ctrl.contributors) {
          if (matches(
              [c.nameEn, c.nameMr, c.phone, c.category, c.categoryCustom])) {
            results.add(Card(
              child: ListTile(
                title: Text(c.displayName(isEnglish: l10n.isEnglish),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  '${l10n.t('वर्गणीदार', 'Contributor')} · ${AppConstants.contributorCategoryLabel(c.category, isEnglish: l10n.isEnglish, customLabel: c.categoryCustom)}',
                ),
                trailing: Text(Formatters.rupees(c.paidAmount),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                onTap: () => ContributorFormSheet.show(context,
                    controller: ctrl, existing: c),
              ),
            ));
          }
        }
      }
      if (_kind == 'all' || _kind == 'payments') {
        for (final p in ctrl.payments) {
          final r = ctrl.receiptForPayment(p.id);
          if (matches([
            p.payerNameEn,
            p.payerNameMr,
            '${p.amount}',
            r?.receiptNumber ?? ''
          ])) {
            results.add(Card(
              child: ListTile(
                title: Text(p.displayName(isEnglish: l10n.isEnglish),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                    '${l10n.t('वर्गणी', 'Payment')} ${r != null ? '· ${r.receiptNumber}' : ''}'),
                trailing: Text(Formatters.rupees(p.amount),
                    style: const TextStyle(
                        color: AppTheme.good, fontWeight: FontWeight.w700)),
                onTap: r == null
                    ? null
                    : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => ReceiptPreviewScreen(
                                  controller: ctrl, receipt: r)),
                        ),
              ),
            ));
          }
        }
      }
      if (_kind == 'all' || _kind == 'expenses') {
        for (final e in ctrl.expenses) {
          if (matches([e.nameEn, e.nameMr, '${e.amount}', e.category])) {
            results.add(Card(
              child: ListTile(
                title: Text(e.displayName(isEnglish: l10n.isEnglish),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(l10n.t('खर्च', 'Expense')),
                trailing: Text('−${Formatters.rupees(e.amount)}',
                    style: const TextStyle(
                        color: AppTheme.bad, fontWeight: FontWeight.w700)),
                onTap: () => ExpenseFormSheet.show(context,
                    controller: ctrl, existing: e),
              ),
            ));
          }
        }
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.search)),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
          children: [
            TextField(
              controller: _queryCtrl,
              autofocus: true,
              decoration: InputDecoration(
                hintText: l10n.t('नाव, प्रकार, पावती किंवा खर्च',
                    'Name, category, receipt or expense'),
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final entry in [
                  ('all', l10n.all),
                  ('people', l10n.t('वर्गणीदार', 'Contributors')),
                  ('payments', l10n.t('भरणे', 'Payments')),
                  ('expenses', l10n.navExpenses),
                ])
                  ChoiceChip(
                    label: Text(entry.$2),
                    selected: _kind == entry.$1,
                    onSelected: (_) => setState(() => _kind = entry.$1),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: q.isEmpty
                  ? EmptyStateView(
                      icon: Icons.search,
                      message: l10n.t('नाव, प्रकार किंवा पावती क्रमांक लिहा.',
                          'Enter a name, category or receipt number.'),
                    )
                  : results.isEmpty
                      ? EmptyStateView(
                          message: l10n.t(
                              'नोंदी सापडल्या नाहीत.', 'No entries found.'))
                      : ListView.separated(
                          itemCount: results.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, i) => results[i],
                        ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
