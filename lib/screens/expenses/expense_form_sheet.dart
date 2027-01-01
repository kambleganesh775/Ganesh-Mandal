import 'package:flutter/material.dart';

import '../../core/config/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/error_formatter.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../models/expense.dart';
import '../../state/app_controller.dart';
import '../../widgets/paired_name_fields.dart';

class ExpenseFormSheet extends StatefulWidget {
  const ExpenseFormSheet({
    super.key,
    required this.controller,
    this.existing,
  });

  final AppController controller;
  final Expense? existing;

  static Future<void> show(
    BuildContext context, {
    required AppController controller,
    Expense? existing,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ExpenseFormSheet(controller: controller, existing: existing),
    );
  }

  @override
  State<ExpenseFormSheet> createState() => _ExpenseFormSheetState();
}

class _ExpenseFormSheetState extends State<ExpenseFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _enCtrl;
  late final TextEditingController _mrCtrl;
  late final TextEditingController _amountCtrl;
  late String _category;
  late String _mode;
  DateTime? _date;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _enCtrl = TextEditingController(text: e?.nameEn ?? '');
    _mrCtrl = TextEditingController(text: e?.nameMr ?? '');
    _amountCtrl = TextEditingController(text: e != null ? '${e.amount}' : '');
    _category = e?.category ?? 'other';
    _mode = e?.paymentMode ?? 'cash';
    _date = e?.expenseDate ?? DateTime.now();
  }

  @override
  void dispose() {
    _enCtrl.dispose();
    _mrCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final l10n = widget.controller.l10n;
    if (!_formKey.currentState!.validate()) return;
    final en = _enCtrl.text.trim();
    final mr = _mrCtrl.text.trim();
    if (en.isEmpty && mr.isEmpty) {
      setState(() => _error = l10n.t('खर्चाचे कारण लिहा.', 'Enter the expense description.'));
      return;
    }
    final seasonId = widget.controller.activeSeason?.id;
    if (seasonId == null) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final finalMr = mr.isNotEmpty ? mr : en;
      final finalEn = en.isNotEmpty ? en : mr;
      final amount = int.tryParse(_amountCtrl.text.trim());
      if (amount == null || amount <= 0) {
        setState(() {
          _error = l10n.t('योग्य रक्कम लिहा.', 'Enter a valid amount.');
          _saving = false;
        });
        return;
      }

      if (widget.existing == null) {
        await widget.controller.expenseService.create(
          seasonId: seasonId,
          nameMr: finalMr,
          nameEn: finalEn,
          amount: amount,
          category: _category,
          paymentMode: _mode,
          expenseDate: _date,
        );
      } else {
        await widget.controller.expenseService.update(
          before: widget.existing!,
          nameMr: finalMr,
          nameEn: finalEn,
          amount: amount,
          category: _category,
          paymentMode: _mode,
          expenseDate: _date,
          billStoragePath: widget.existing!.billStoragePath,
        );
      }

      await widget.controller.refreshSeasonData();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _error = ErrorFormatter.friendly(e, isEnglish: l10n.isEnglish));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.controller.l10n;
    final isEdit = widget.existing != null;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEdit
                    ? l10n.t('खर्चाची नोंद बदला', 'Edit expense entry')
                    : l10n.t('खर्च नोंदवा', 'Record expense'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.wine),
              ),
              const SizedBox(height: 14),
              PairedNameFields(
                englishController: _enCtrl,
                marathiController: _mrCtrl,
                l10n: l10n,
                englishLabel: l10n.t('खर्चाचे कारण (English)', 'Expense description (English)'),
                marathiLabel: l10n.t('खर्चाचे कारण (मराठी)', 'Expense description (Marathi)'),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l10n.t('रक्कम ₹', 'Amount ₹')),
                validator: (v) => Validators.positiveAmount(v, isEnglish: l10n.isEnglish),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: InputDecoration(labelText: l10n.t('प्रकार', 'Category')),
                items: AppConstants.expenseCategories
                    .map((c) => DropdownMenuItem(
                          value: c.key,
                          child: Text(c.label(isEnglish: l10n.isEnglish)),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _category = v ?? 'other'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _mode,
                decoration: InputDecoration(labelText: l10n.t('पद्धत', 'Method')),
                items: AppConstants.expenseModes
                    .map((m) => DropdownMenuItem(
                          value: m.key,
                          child: Text(m.label(isEnglish: l10n.isEnglish)),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _mode = v ?? 'cash'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today, size: 17),
                label: Text('${l10n.t('दिनांक', 'Date')}: ${_date != null ? Formatters.shortDate(_date) : '-'}'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: const TextStyle(color: AppTheme.bad, fontSize: 13)),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      child: Text(l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Text(l10n.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
