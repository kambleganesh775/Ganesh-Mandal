import 'package:flutter/material.dart';

import '../../core/config/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/error_formatter.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../models/contributor.dart';
import '../../state/app_controller.dart';
import '../../widgets/paired_name_fields.dart';
import '../receipts/receipt_preview_screen.dart';

class ContributorFormSheet extends StatefulWidget {
  const ContributorFormSheet({
    super.key,
    required this.controller,
    this.existing,
    this.defaultCommitteeMember = false,
  });

  final AppController controller;
  final Contributor? existing;
  final bool defaultCommitteeMember;

  static Future<void> show(
    BuildContext context, {
    required AppController controller,
    Contributor? existing,
    bool defaultCommitteeMember = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ContributorFormSheet(
        controller: controller,
        existing: existing,
        defaultCommitteeMember: defaultCommitteeMember,
      ),
    );
  }

  @override
  State<ContributorFormSheet> createState() => _ContributorFormSheetState();
}

class _ContributorFormSheetState extends State<ContributorFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _enCtrl;
  late final TextEditingController _mrCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _goalCtrl;
  late final TextEditingController _customCatCtrl;
  final _paidNowCtrl = TextEditingController();
  late String _category;
  late bool _isCommittee;
  bool _recordPaymentNow = false;
  String _paymentMode = 'cash';
  DateTime _paymentDate = DateTime.now();
  bool _upiConfirmed = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _enCtrl = TextEditingController(text: e?.nameEn ?? '');
    _mrCtrl = TextEditingController(text: e?.nameMr ?? '');
    _phoneCtrl = TextEditingController(text: e?.phone ?? '');
    _goalCtrl = TextEditingController(text: e != null ? '${e.expectedAmount}' : '');
    _customCatCtrl = TextEditingController(text: e?.categoryCustom ?? '');
    _category = e?.category ?? 'resident';
    _isCommittee = e?.isCommitteeMember ?? widget.defaultCommitteeMember;
  }

  @override
  void dispose() {
    _enCtrl.dispose();
    _mrCtrl.dispose();
    _phoneCtrl.dispose();
    _goalCtrl.dispose();
    _customCatCtrl.dispose();
    _paidNowCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPaymentDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _paymentDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _paymentDate = picked);
  }

  Future<void> _save() async {
    final l10n = widget.controller.l10n;
    if (!_formKey.currentState!.validate()) return;
    final en = _enCtrl.text.trim();
    final mr = _mrCtrl.text.trim();
    if (en.isEmpty && mr.isEmpty) {
      setState(() => _error = l10n.t('किमान एका भाषेत नाव लिहा.', 'Enter a name in at least one language.'));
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
      final expected = int.tryParse(_goalCtrl.text.trim());
      if (expected == null || expected <= 0) {
        setState(() {
          _error = l10n.t('योग्य अपेक्षित रक्कम लिहा.', 'Enter a valid expected amount.');
          _saving = false;
        });
        return;
      }
      final phone = Validators.normalizePhone(_phoneCtrl.text);

      if (widget.existing == null) {
        int? paidNow;
        if (_recordPaymentNow) {
          paidNow = int.tryParse(_paidNowCtrl.text.trim());
          if (paidNow == null || paidNow <= 0 || paidNow > expected) {
            setState(() {
              _error = l10n.t(
                'जमा रक्कम 1 ते अपेक्षित वर्गणीच्या दरम्यान असावी.',
                'Paid amount must be between 1 and expected contribution.',
              );
              _saving = false;
            });
            return;
          }
          if (_paymentMode == 'upi' && !_upiConfirmed) {
            setState(() {
              _error = l10n.t(
                'कृपया रक्कम जमा झाल्याची खात्री करा.',
                'Please confirm that UPI payment was received.',
              );
              _saving = false;
            });
            return;
          }
        }

        final created = await widget.controller.contributorService.create(
          seasonId: seasonId,
          nameMr: finalMr,
          nameEn: finalEn,
          phone: phone,
          category: _category,
          categoryCustom: _category == 'other' ? _customCatCtrl.text.trim() : '',
          expectedAmount: expected,
          isCommitteeMember: _isCommittee,
        );

        if (_recordPaymentNow && paidNow != null) {
          final receipt = await widget.controller.paymentService.recordPayment(
            seasonId: seasonId,
            contributorId: created.id,
            payerNameMr: finalMr,
            payerNameEn: finalEn,
            amount: paidNow,
            paymentMode: _paymentMode,
            paymentDate: _paymentDate,
          );
          await widget.controller.refreshSeasonData();
          if (mounted) {
            final navigator = Navigator.of(context);
            navigator.pop();
            navigator.push(
              MaterialPageRoute(
                builder: (_) => ReceiptPreviewScreen(
                  controller: widget.controller,
                  receipt: receipt,
                ),
              ),
            );
          }
          return;
        }
      } else {
        await widget.controller.contributorService.update(
          before: widget.existing!,
          nameMr: finalMr,
          nameEn: finalEn,
          phone: phone,
          category: _category,
          categoryCustom: _category == 'other' ? _customCatCtrl.text.trim() : '',
          expectedAmount: expected,
          isCommitteeMember: _isCommittee,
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
    final availableCategories = AppConstants.contributorCategories
        .where((c) => c.key != 'unclassified' || _category == 'unclassified')
        .toList();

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
                    ? l10n.t('वर्गणीदाराची माहिती बदला', 'Edit contributor details')
                    : (widget.defaultCommitteeMember
                        ? l10n.t('नवीन मंडळ सदस्य', 'New committee member')
                        : l10n.t('नवीन वर्गणीदार', 'New contributor')),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.wine),
              ),
              const SizedBox(height: 14),
              PairedNameFields(
                englishController: _enCtrl,
                marathiController: _mrCtrl,
                l10n: l10n,
                englishLabel: l10n.t('नाव इंग्रजीत', 'Name in English'),
                marathiLabel: l10n.t('नाव मराठीत', 'Name in Marathi'),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: l10n.t('मोबाइल (ऐच्छिक)', 'Mobile (optional)'),
                ),
                validator: (v) => Validators.optionalPhone(v, isEnglish: l10n.isEnglish),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: InputDecoration(
                  labelText: l10n.t('वर्गणीदाराचा प्रकार', 'Contributor category'),
                ),
                items: availableCategories
                    .map((c) => DropdownMenuItem(
                          value: c.key,
                          child: Text(c.label(isEnglish: l10n.isEnglish)),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _category = v ?? 'resident'),
              ),
              if (_category == 'other') ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _customCatCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.t('इतर प्रकाराचे नाव', 'Other category name'),
                  ),
                  validator: (v) => _category == 'other'
                      ? Validators.requiredText(
                          v,
                          message: l10n.t('प्रकाराचे नाव लिहा.', 'Enter category name.'),
                        )
                      : null,
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _goalCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.t('अपेक्षित वर्गणी ₹', 'Expected contribution ₹'),
                  helperText: isEdit
                      ? '${l10n.t('आधीच जमा', 'Already paid')}: ${Formatters.rupees(widget.existing!.paidAmount)}'
                      : null,
                ),
                validator: (v) {
                  final base = Validators.positiveAmount(v, isEnglish: l10n.isEnglish);
                  if (base != null) return base;
                  final parsed = int.tryParse(v?.trim() ?? '');
                  if (isEdit && parsed != null && parsed < widget.existing!.paidAmount) {
                    return l10n.t(
                      'अपेक्षित रक्कम जमा रकमेपेक्षा कमी असू शकत नाही.',
                      'Expected amount cannot be less than paid amount.',
                    );
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _isCommittee,
                title: Text(l10n.t('मंडळ सदस्य म्हणून नोंद करा', 'Include in committee member list')),
                onChanged: (v) => setState(() => _isCommittee = v ?? false),
              ),
              if (!isEdit) ...[
                const Divider(height: 16),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _recordPaymentNow,
                  title: Text(
                    l10n.t('आत्ताच भरणा नोंदवा व पावती तयार करा', 'Record payment & issue receipt now'),
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppTheme.wine),
                  ),
                  onChanged: (v) {
                    setState(() {
                      _recordPaymentNow = v;
                      if (v && _paidNowCtrl.text.trim().isEmpty && _goalCtrl.text.trim().isNotEmpty) {
                        _paidNowCtrl.text = _goalCtrl.text.trim();
                      }
                    });
                  },
                ),
                if (_recordPaymentNow) ...[
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _paidNowCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: l10n.t('आत्ता जमा रक्कम ₹', 'Amount paid now ₹'),
                    ),
                    validator: (v) {
                      if (!_recordPaymentNow) return null;
                      final goal = int.tryParse(_goalCtrl.text.trim());
                      return Validators.positiveAmount(
                        v,
                        isEnglish: l10n.isEnglish,
                        maxAllowed: goal,
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _paymentMode,
                    decoration: InputDecoration(labelText: l10n.t('भरणा पद्धत', 'Payment method')),
                    items: AppConstants.contributionModes
                        .map((m) => DropdownMenuItem(
                              value: m.key,
                              child: Text(m.label(isEnglish: l10n.isEnglish)),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _paymentMode = v ?? 'cash'),
                  ),
                  if (_paymentMode == 'upi')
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
                    onPressed: _pickPaymentDate,
                    icon: const Icon(Icons.calendar_today, size: 17),
                    label: Text('${l10n.t('दिनांक', 'Date')}: ${Formatters.shortDate(_paymentDate)}'),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
              if (_error != null) ...[
                Text(_error!, style: const TextStyle(color: AppTheme.bad, fontSize: 13)),
                const SizedBox(height: 8),
              ],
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
                          : Text(
                              !isEdit && _recordPaymentNow
                                  ? l10n.t('जतन व पावती', 'Save & receipt')
                                  : l10n.save,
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
