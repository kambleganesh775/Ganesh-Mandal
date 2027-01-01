import 'package:flutter/material.dart';

import '../../core/config/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/error_formatter.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../models/contribution_payment.dart';
import '../../models/contributor.dart';
import '../../state/app_controller.dart';
import '../../widgets/paired_name_fields.dart';
import '../receipts/receipt_preview_screen.dart';

class PaymentFormSheet extends StatefulWidget {
  const PaymentFormSheet({
    super.key,
    required this.controller,
    this.preferredContributorId,
    this.editingPayment,
  });

  final AppController controller;
  final String? preferredContributorId;
  final ContributionPayment? editingPayment;

  static Future<void> show(
    BuildContext context, {
    required AppController controller,
    String? preferredContributorId,
    ContributionPayment? editingPayment,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => PaymentFormSheet(
        controller: controller,
        preferredContributorId: preferredContributorId,
        editingPayment: editingPayment,
      ),
    );
  }

  @override
  State<PaymentFormSheet> createState() => _PaymentFormSheetState();
}

class _PaymentFormSheetState extends State<PaymentFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _enCtrl = TextEditingController();
  final _mrCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  String? _selectedContributorId;
  String _mode = 'cash';
  DateTime _date = DateTime.now();
  bool _saving = false;
  bool _upiConfirmed = false;
  String? _error;

  List<Contributor> get _eligibleContributors {
    final edit = widget.editingPayment;
    return widget.controller.contributors.where((c) {
      if (edit != null && c.id == edit.contributorId) return true;
      return c.pendingAmount > 0;
    }).toList();
  }

  Contributor? get _selectedContributor {
    for (final c in _eligibleContributors) {
      if (c.id == _selectedContributorId) return c;
    }
    return null;
  }

  int get _maxAllowedForSelection {
    final c = _selectedContributor;
    if (c == null) return 0;
    final edit = widget.editingPayment;
    if (edit != null && edit.contributorId == c.id) {
      return c.pendingAmount + edit.amount;
    }
    return c.pendingAmount;
  }

  @override
  void initState() {
    super.initState();
    final edit = widget.editingPayment;
    final eligible = _eligibleContributors;
    if (edit != null) {
      _selectedContributorId = edit.contributorId;
      _enCtrl.text = edit.payerNameEn;
      _mrCtrl.text = edit.payerNameMr;
      _amountCtrl.text = '${edit.amount}';
      _mode = edit.paymentMode;
      _date = edit.paymentDate;
      _upiConfirmed = true;
    } else if (eligible.isNotEmpty) {
      final preferred = eligible.where((c) => c.id == widget.preferredContributorId).firstOrNull ??
          eligible.first;
      _selectedContributorId = preferred.id;
      _enCtrl.text = preferred.nameEn;
      _mrCtrl.text = preferred.nameMr;
    }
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
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    final l10n = widget.controller.l10n;
    if (!_formKey.currentState!.validate()) return;
    final contributor = _selectedContributor;
    final seasonId = widget.controller.activeSeason?.id;
    if (contributor == null || seasonId == null) return;

    if (_mode == 'upi' && !_upiConfirmed) {
      setState(() => _error = l10n.t(
            'कृपया रक्कम जमा झाल्याची खात्री करा.',
            'Please confirm that UPI payment was received.',
          ));
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final amount = int.tryParse(_amountCtrl.text.trim());
      if (amount == null || amount <= 0) {
        setState(() {
          _error = l10n.t('योग्य रक्कम लिहा.', 'Enter a valid amount.');
          _saving = false;
        });
        return;
      }
      final mr = _mrCtrl.text.trim().isNotEmpty ? _mrCtrl.text.trim() : contributor.nameMr;
      final en = _enCtrl.text.trim().isNotEmpty ? _enCtrl.text.trim() : contributor.nameEn;

      if (widget.editingPayment != null) {
        await widget.controller.paymentService.editPayment(
          paymentId: widget.editingPayment!.id,
          newContributorId: contributor.id,
          payerNameMr: mr,
          payerNameEn: en,
          amount: amount,
          paymentMode: _mode,
          paymentDate: _date,
        );
        await widget.controller.refreshSeasonData();
        if (mounted) Navigator.pop(context);
      } else {
        final receipt = await widget.controller.paymentService.recordPayment(
          seasonId: seasonId,
          contributorId: contributor.id,
          payerNameMr: mr,
          payerNameEn: en,
          amount: amount,
          paymentMode: _mode,
          paymentDate: _date,
        );
        await widget.controller.refreshSeasonData();
        if (mounted) {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ReceiptPreviewScreen(
                controller: widget.controller,
                receipt: receipt,
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = ErrorFormatter.friendly(e, isEnglish: l10n.isEnglish));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.controller.l10n;
    final eligible = _eligibleContributors;
    final isEdit = widget.editingPayment != null;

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
        child: eligible.isEmpty
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.t(
                      'कोणाचीही वर्गणी बाकी नाही. प्रथम नवीन वर्गणीदार जोडा.',
                      'No pending contributions. Add a contributor first.',
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(l10n.close),
                  ),
                ],
              )
            : Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isEdit
                          ? l10n.t('वर्गणी नोंद बदला', 'Edit contribution entry')
                          : l10n.t('वर्गणी आणि पावती', 'Contribution and receipt'),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.wine),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedContributorId,
                      decoration: InputDecoration(
                        labelText: l10n.t('वर्गणीदार', 'Contributor'),
                      ),
                      items: eligible
                          .map((c) => DropdownMenuItem(
                                value: c.id,
                                child: Text(
                                  '${c.displayName(isEnglish: l10n.isEnglish)} · ${Formatters.rupees(c.pendingAmount)}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                          .toList(),
                      onChanged: (v) {
                        setState(() {
                          _selectedContributorId = v;
                          final c = _selectedContributor;
                          if (c != null) {
                            _enCtrl.text = c.nameEn;
                            _mrCtrl.text = c.nameMr;
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    if (_selectedContributor != null)
                      Text(
                        '${l10n.t('जास्तीत जास्त रक्कम', 'Maximum allowed')}: ${Formatters.rupees(_maxAllowedForSelection)}',
                        style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                      ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _amountCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l10n.t('रक्कम ₹', 'Amount ₹')),
                      validator: (v) => Validators.positiveAmount(
                        v,
                        isEnglish: l10n.isEnglish,
                        maxAllowed: _maxAllowedForSelection,
                      ),
                    ),
                    const SizedBox(height: 12),
                    PairedNameFields(
                      englishController: _enCtrl,
                      marathiController: _mrCtrl,
                      l10n: l10n,
                      englishLabel: l10n.t('पावतीवरील नाव (English)', 'Receipt name (English)'),
                      marathiLabel: l10n.t('पावतीवरील नाव (मराठी)', 'Receipt name (Marathi)'),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _mode,
                      decoration: InputDecoration(labelText: l10n.t('भरणा पद्धत', 'Payment method')),
                      items: AppConstants.contributionModes
                          .map((m) => DropdownMenuItem(
                                value: m.key,
                                child: Text(m.label(isEnglish: l10n.isEnglish)),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _mode = v ?? 'cash'),
                    ),
                    if (_mode == 'upi')
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _upiConfirmed,
                        title: Text(
                          l10n.t(
                            'मंडळाच्या खात्यात रक्कम जमा झाल्याची खात्री केली आहे.',
                            'I verified that the mandal received this amount.',
                          ),
                          style: const TextStyle(fontSize: 13),
                        ),
                        onChanged: (v) => setState(() => _upiConfirmed = v ?? false),
                      ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today, size: 17),
                      label: Text('${l10n.t('दिनांक', 'Date')}: ${Formatters.shortDate(_date)}'),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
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
                            onPressed: _saving ? null : _submit,
                            child: _saving
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : Text(
                                    isEdit
                                        ? l10n.save
                                        : l10n.t('पावती तयार करा', 'Save & receipt'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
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
