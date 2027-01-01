import 'dart:io';

import 'package:csv/csv.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/config/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/error_formatter.dart';
import '../../core/utils/financial_reports_pdf.dart';
import '../../core/utils/formatters.dart';
import '../../state/app_controller.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _selectedMonth = 'all';
  bool _busyPdf = false;

  Future<void> _shareProfitLossPdf() async {
    final ctrl = widget.controller;
    final l10n = ctrl.l10n;
    final year = ctrl.activeSeason?.seasonYear ?? DateTime.now().year;
    final filteredPayments = ctrl.payments.where((p) {
      if (_selectedMonth == 'all') return true;
      return Formatters.isoDate(p.paymentDate).substring(0, 7) == _selectedMonth;
    }).toList();
    final filteredExpenses = ctrl.expenses.where((e) {
      if (_selectedMonth == 'all') return true;
      final key = e.expenseDate != null ? Formatters.isoDate(e.expenseDate!).substring(0, 7) : 'undated';
      return key == _selectedMonth;
    }).toList();

    setState(() => _busyPdf = true);
    try {
      final bytes = await FinancialReportsPdf.buildProfitAndLoss(
        seasonYear: year,
        periodLabel: _selectedMonth == 'all'
            ? l10n.t('संपूर्ण वर्ष', 'Full Year')
            : (_selectedMonth == 'undated' ? l10n.t('दिनांक नाही', 'Undated') : _selectedMonth),
        contributors: ctrl.contributors,
        payments: filteredPayments,
        expenses: filteredExpenses,
        isEnglish: l10n.isEnglish,
      );
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/mandal-profit-loss-$year.pdf');
      await file.writeAsBytes(bytes);
      await Share.shareXFiles([XFile(file.path)], text: 'Profit & Loss Report - $year');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ErrorFormatter.friendly(e, isEnglish: l10n.isEnglish))));
      }
    } finally {
      if (mounted) setState(() => _busyPdf = false);
    }
  }

  Future<void> _shareBalanceSheetPdf() async {
    final ctrl = widget.controller;
    final l10n = ctrl.l10n;
    final year = ctrl.activeSeason?.seasonYear ?? DateTime.now().year;

    setState(() => _busyPdf = true);
    try {
      final bytes = await FinancialReportsPdf.buildBalanceSheet(
        seasonYear: year,
        openingBalance: ctrl.openingBalance,
        contributors: ctrl.contributors,
        payments: ctrl.payments,
        expenses: ctrl.expenses,
        isEnglish: l10n.isEnglish,
      );
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/mandal-balance-sheet-$year.pdf');
      await file.writeAsBytes(bytes);
      await Share.shareXFiles([XFile(file.path)], text: 'Balance Sheet - $year');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ErrorFormatter.friendly(e, isEnglish: l10n.isEnglish))));
      }
    } finally {
      if (mounted) setState(() => _busyPdf = false);
    }
  }

  Future<void> _exportCsv() async {
    final ctrl = widget.controller;
    final l10n = ctrl.l10n;
    final year = ctrl.activeSeason?.seasonYear ?? DateTime.now().year;
    final contribMap = {for (final c in ctrl.contributors) c.id: c};

    final filteredPayments = ctrl.payments.where((p) {
      if (_selectedMonth == 'all') return true;
      return Formatters.isoDate(p.paymentDate).substring(0, 7) == _selectedMonth;
    }).toList();

    final filteredExpenses = ctrl.expenses.where((e) {
      if (_selectedMonth == 'all') return true;
      final key = e.expenseDate != null ? Formatters.isoDate(e.expenseDate!).substring(0, 7) : 'undated';
      return key == _selectedMonth;
    }).toList();

    final totalIn = filteredPayments.fold<int>(0, (s, p) => s + p.amount);
    final totalOut = filteredExpenses.fold<int>(0, (s, e) => s + e.amount);
    final surplus = totalIn - totalOut;
    final opening = _selectedMonth == 'all' ? ctrl.openingBalance : 0;
    final pendingReceivable = ctrl.contributors.fold<int>(0, (s, c) => s + c.pendingAmount);

    // Combine chronological ledger entries with running balance
    final entries = <Map<String, dynamic>>[
      ...filteredPayments.map((p) {
        final r = ctrl.receiptForPayment(p.id);
        final catKey = contribMap[p.contributorId]?.category ?? 'unclassified';
        return {
          'date': p.paymentDate,
          'ref': r?.receiptNumber ?? '-',
          'particulars': 'Contribution - ${p.displayName(isEnglish: l10n.isEnglish)}',
          'category': AppConstants.contributorCategoryLabel(catKey, isEnglish: true),
          'mode': AppConstants.paymentModeLabel(p.paymentMode, isEnglish: true),
          'debit': 0,
          'credit': p.amount,
        };
      }),
      ...filteredExpenses.map((e) => {
            'date': e.expenseDate ?? DateTime(year, 1, 1),
            'hasDate': e.expenseDate != null,
            'ref': 'EXP',
            'particulars': e.displayName(isEnglish: l10n.isEnglish),
            'category': AppConstants.expenseCategoryLabel(e.category, isEnglish: true),
            'mode': AppConstants.paymentModeLabel(e.paymentMode, isEnglish: true),
            'debit': e.amount,
            'credit': 0,
          }),
    ]..sort((a, b) => (a['date'] as DateTime).compareTo(b['date'] as DateTime));

    final rows = <List<dynamic>>[
      [AppConstants.mandalNameEn.toUpperCase()],
      ['Est. ${AppConstants.mandalEstYear}', 'Reg. No. ${AppConstants.mandalRegEn}'],
      ['STATEMENT OF ACCOUNTS & TRANSACTION LEDGER'],
      ['Festival Year', year, 'Period', _selectedMonth == 'all' ? 'Full Year' : _selectedMonth],
      ['Generated On', Formatters.shortDate(DateTime.now())],
      [],
      ['FINANCIAL SUMMARY', 'Amount (INR)'],
      if (_selectedMonth == 'all') ['Opening Balance', opening],
      ['Total Income (Contributions)', totalIn],
      ['Total Expenditure (Expenses)', totalOut],
      [surplus >= 0 ? 'Net Surplus (Profit)' : 'Net Deficit (Loss)', surplus],
      if (_selectedMonth == 'all') ['Closing Balance', opening + surplus],
      ['Memo: Pending Contributions Receivable', pendingReceivable],
      [],
      [
        'Sr. No.',
        'Date',
        'Receipt / Ref No.',
        'Particulars',
        'Category',
        'Payment Mode',
        'Debit / Expense (INR)',
        'Credit / Income (INR)',
        'Running Balance (INR)',
      ],
    ];

    int running = opening;
    for (int i = 0; i < entries.length; i++) {
      final item = entries[i];
      final debit = item['debit'] as int;
      final credit = item['credit'] as int;
      running = running + credit - debit;
      final dateStr = item['hasDate'] == false ? '-' : Formatters.shortDate(item['date'] as DateTime);
      rows.add([
        i + 1,
        dateStr,
        item['ref'],
        item['particulars'],
        item['category'],
        item['mode'],
        debit > 0 ? debit : '',
        credit > 0 ? credit : '',
        running,
      ]);
    }

    rows.add([
      '',
      '',
      '',
      'TOTAL',
      '',
      '',
      totalOut,
      totalIn,
      running,
    ]);

    final csvData = const ListToCsvConverter().convert(rows);
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/Gopal_Krishna_Mandal_Ledger_$year.csv');
      await file.writeAsString('\uFEFF$csvData');
      await Share.shareXFiles([XFile(file.path)], text: 'Mandal Statement & Ledger - $year');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ErrorFormatter.friendly(e, isEnglish: l10n.isEnglish))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final l10n = ctrl.l10n;

    final months = <String>{
      ...ctrl.payments.map((p) => Formatters.isoDate(p.paymentDate).substring(0, 7)),
      ...ctrl.expenses.map((e) => e.expenseDate != null ? Formatters.isoDate(e.expenseDate!).substring(0, 7) : 'undated'),
    }.toList()
      ..sort((a, b) => b.compareTo(a));

    final filteredPayments = ctrl.payments.where((p) {
      if (_selectedMonth == 'all') return true;
      return Formatters.isoDate(p.paymentDate).substring(0, 7) == _selectedMonth;
    }).toList();

    final filteredExpenses = ctrl.expenses.where((e) {
      if (_selectedMonth == 'all') return true;
      final key = e.expenseDate != null ? Formatters.isoDate(e.expenseDate!).substring(0, 7) : 'undated';
      return key == _selectedMonth;
    }).toList();

    final income = filteredPayments.fold<int>(0, (s, p) => s + p.amount);
    final outflow = filteredExpenses.fold<int>(0, (s, e) => s + e.amount);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('हिशोब रिपोर्ट', 'Financial report'))),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
          DropdownButtonFormField<String>(
            initialValue: _selectedMonth,
            decoration: InputDecoration(labelText: l10n.t('कालावधी', 'Period')),
            items: [
              DropdownMenuItem(value: 'all', child: Text(l10n.t('संपूर्ण वर्ष', 'Full year'))),
              ...months.map((m) => DropdownMenuItem(
                    value: m,
                    child: Text(m == 'undated' ? l10n.t('दिनांक नाही', 'No date') : m),
                  )),
            ],
            onChanged: (v) => setState(() => _selectedMonth = v ?? 'all'),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.t('जमा', 'Income'), style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text(
                          Formatters.rupees(income),
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.good),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.t('खर्च', 'Expenses'), style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text(
                          Formatters.rupees(outflow),
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.bad),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${l10n.t('कालावधीतील फरक', 'Period balance')}: ${Formatters.rupees(income - outflow)}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  if (_selectedMonth == 'all') ...[
                    const SizedBox(height: 4),
                    Text(
                      '${l10n.t('सुरुवातीची शिल्लक', 'Opening balance')} ${Formatters.rupees(ctrl.openingBalance)} · '
                      '${l10n.t('अंतिम', 'Closing')} ${Formatters.rupees(ctrl.openingBalance + income - outflow)}',
                      style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            l10n.t('भरणा पद्धतीनुसार', 'By payment method'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: AppConstants.expenseModes.map((mode) {
                final mIn = filteredPayments
                    .where((p) => p.paymentMode == mode.key)
                    .fold<int>(0, (s, p) => s + p.amount);
                final mOut = filteredExpenses
                    .where((e) => e.paymentMode == mode.key)
                    .fold<int>(0, (s, e) => s + e.amount);
                return ListTile(
                  title: Text(mode.label(isEnglish: l10n.isEnglish), style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    '${l10n.t('जमा', 'Income')} ${Formatters.rupees(mIn)} · ${l10n.t('खर्च', 'Expenses')} ${Formatters.rupees(mOut)}',
                    style: const TextStyle(fontSize: 12, color: AppTheme.muted),
                  ),
                  trailing: Text(
                    Formatters.rupees(mIn - mOut),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _busyPdf ? null : _shareProfitLossPdf,
            icon: const Icon(Icons.assessment_outlined),
            label: Text(l10n.t('नफा व तोटा PDF शेअर करा', 'Profit & Loss PDF')),
          ),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.wine),
            onPressed: _busyPdf ? null : _shareBalanceSheetPdf,
            icon: const Icon(Icons.account_balance_outlined),
            label: Text(l10n.t('ताळेबंद (Balance Sheet) PDF', 'Balance Sheet PDF')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _exportCsv,
            icon: const Icon(Icons.download_outlined),
            label: Text(l10n.t('CSV रिपोर्ट शेअर / डाउनलोड', 'Export CSV report')),
          ),
        ],
      ),
      ),
    );
  }
}
