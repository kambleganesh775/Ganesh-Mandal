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

    final rows = <List<dynamic>>[
      ['Year', 'Type', 'Name', 'Amount', 'Mode', 'Date', 'Receipt Number'],
    ];

    for (final p in ctrl.payments) {
      final monthKey = Formatters.isoDate(p.paymentDate).substring(0, 7);
      if (_selectedMonth != 'all' && monthKey != _selectedMonth) continue;
      final r = ctrl.receiptForPayment(p.id);
      rows.add([
        year,
        'Income',
        p.displayName(isEnglish: l10n.isEnglish),
        p.amount,
        AppConstants.paymentModeLabel(p.paymentMode, isEnglish: l10n.isEnglish),
        Formatters.isoDate(p.paymentDate),
        r?.receiptNumber ?? '',
      ]);
    }

    for (final e in ctrl.expenses) {
      final monthKey = e.expenseDate != null ? Formatters.isoDate(e.expenseDate!).substring(0, 7) : 'undated';
      if (_selectedMonth != 'all' && monthKey != _selectedMonth) continue;
      rows.add([
        year,
        'Expense',
        e.displayName(isEnglish: l10n.isEnglish),
        e.amount,
        AppConstants.paymentModeLabel(e.paymentMode, isEnglish: l10n.isEnglish),
        e.expenseDate != null ? Formatters.isoDate(e.expenseDate!) : '',
        '',
      ]);
    }

    final csvData = const ListToCsvConverter().convert(rows);
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/mandal-report-$year.csv');
      await file.writeAsString('\uFEFF$csvData');
      await Share.shareXFiles([XFile(file.path)], text: 'Mandal Report $year');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ErrorFormatter.friendly(e, isEnglish: l10n.isEnglish))));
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
      body: ListView(
        padding: const EdgeInsets.all(16),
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
    );
  }
}
