import 'package:flutter/material.dart';

import '../../core/config/app_constants.dart';
import '../../core/config/app_permissions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/error_formatter.dart';
import '../../core/utils/formatters.dart';
import '../../services/biometric_service.dart';
import '../../state/app_controller.dart';
import 'about_legal_screen.dart';
import 'upi_screen.dart';
import 'users_permissions_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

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
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(signed: true),
          decoration: InputDecoration(
            labelText: l10n.t('सुरुवातीची शिल्लक ₹', 'Opening balance ₹'),
          ),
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

  Future<void> _startNewSeason(BuildContext context) async {
    final l10n = controller.l10n;
    final currentYear =
        controller.activeSeason?.seasonYear ?? DateTime.now().year;
    final yearCtrl = TextEditingController(text: '${currentYear + 1}');
    final openingCtrl =
        TextEditingController(text: '${controller.currentBalance}');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title:
            Text(l10n.t('नवीन उत्सव वर्ष सुरू करा', 'Start new festival year')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.t(
                'सध्याचे वर्ष संग्रहित होऊन नवीन उत्सव वर्ष सुरू होईल.',
                'The current active year will be archived and a new festival year will start.',
              ),
              style: const TextStyle(fontSize: 13, color: AppTheme.muted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: yearCtrl,
              keyboardType: TextInputType.number,
              decoration:
                  InputDecoration(labelText: l10n.t('नवीन वर्ष', 'New year')),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: openingCtrl,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              decoration: InputDecoration(
                  labelText:
                      l10n.t('सुरुवातीची शिल्लक ₹', 'Opening balance ₹')),
            ),
          ],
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
    final year = int.tryParse(yearCtrl.text.trim());
    final opening = int.tryParse(openingCtrl.text.trim()) ?? 0;
    yearCtrl.dispose();
    openingCtrl.dispose();
    if (ok != true) return;
    if (year == null || year <= currentYear) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.t(
                'कृपया $currentYear पेक्षा मोठे वैध वर्ष टाका.',
                'Please enter a valid year greater than $currentYear.',
              ),
            ),
          ),
        );
      }
      return;
    }

    try {
      await controller.seasonsService.startNewSeason(
        newYear: year,
        openingBalance: opening,
      );
      await controller.refreshAll();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(ErrorFormatter.friendly(e, isEnglish: l10n.isEnglish))));
      }
    }
  }

  Future<void> _confirmClearAllData(BuildContext context) async {
    final l10n = controller.l10n;
    final season = controller.activeSeason;
    if (season == null) return;

    final confirmCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final typedDelete = confirmCtrl.text.trim().toUpperCase() == 'DELETE';
          return AlertDialog(
            title: Text(
              l10n.t('सर्व नोंदी काढायच्या का?', 'Delete all entries?'),
              style: const TextStyle(color: AppTheme.bad),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.t(
                    'उत्सव वर्ष ${season.seasonYear} मधील सर्व वर्गणीदार, भरणा नोंदी, पावत्या, खर्च, अंदाजपत्रक आणि कार्यक्रम कायमचे delete होतील आणि पावती क्रमांक पुन्हा 0001 पासून सुरू होईल.',
                    'All contributors, payments, receipts, expenses, budgets, and events for ${season.seasonYear} will be permanently deleted, and receipt numbering will reset to 0001.',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirmCtrl,
                  onChanged: (_) => setDialogState(() {}),
                  decoration: InputDecoration(
                    labelText: l10n.t('खात्रीसाठी DELETE लिहा', 'Type DELETE to confirm'),
                    hintText: 'DELETE',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.bad),
                onPressed: typedDelete ? () => Navigator.pop(ctx, true) : null,
                child: Text(l10n.t('सर्व Delete करा', 'Delete all')),
              ),
            ],
          );
        },
      ),
    );
    confirmCtrl.dispose();
    if (ok != true) return;

    // Require biometric re-authentication if enabled on this device
    if (await BiometricService.isEnabled()) {
      final verified = await BiometricService.authenticate(
        reason: l10n.t(
          'सर्व नोंदी Delete करण्यापूर्वी सत्यापित करा',
          'Verify identity before deleting all entries',
        ),
      );
      if (!verified) return;
    }

    try {
      await controller.toolsService.clearAllSeasonData(season.id);
      await controller.refreshAll();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.t('सर्व नोंदी यशस्वीरीत्या delete झाल्या.', 'All entries deleted successfully.'),
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ErrorFormatter.friendly(e, isEnglish: l10n.isEnglish))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final l10n = controller.l10n;
        final archived = controller.seasons.where((s) => !s.isActive).toList();
        return Scaffold(
          appBar: AppBar(title: Text(l10n.navSettings)),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
              Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppTheme.soft,
                    child: Icon(Icons.person, color: AppTheme.accent),
                  ),
                  title: Text(
                    controller.profile?.fullName.isNotEmpty == true
                        ? controller.profile!.fullName
                        : (controller.auth.currentUser?.email ?? ''),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(controller.auth.currentUser?.email ?? ''),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.t('ॲपची भाषा', 'App language'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'mr', label: Text('मराठी')),
                          ButtonSegment(value: 'en', label: Text('English')),
                        ],
                        selected: {controller.languageCode},
                        onSelectionChanged: (s) =>
                            controller.setLanguage(s.first),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (controller.isAdmin) ...[
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.admin_panel_settings_outlined,
                        color: AppTheme.wine),
                    title: Text(
                      l10n.t('Users आणि Permissions', 'Users & Permissions'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      l10n.t('नवीन users मंजूर करा आणि permissions द्या',
                          'Approve users and manage permissions'),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              UsersPermissionsScreen(controller: controller)),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (controller.hasPermission(AppPermissions.manageSettings)) ...[
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.account_balance_wallet_outlined,
                        color: AppTheme.good),
                    title: Text(l10n.t('सुरुवातीची शिल्लक', 'Opening balance'),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(Formatters.rupees(controller.openingBalance)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _editOpeningBalance(context),
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.qr_code_2_rounded,
                        color: AppTheme.accent),
                    title: Text(l10n.t('UPI तपशील', 'UPI details'),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      controller.settings.upiId.isNotEmpty
                          ? controller.settings.upiId
                          : l10n.t('सेट केलेले नाही', 'Not configured'),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => UpiScreen(controller: controller)),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: () => _startNewSeason(context),
                  icon: const Icon(Icons.archive_outlined),
                  label: Text(l10n.t(
                      'नवीन उत्सव वर्ष सुरू करा', 'Start new festival year')),
                ),
              ],
              if (archived.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text(
                  l10n.t('वर्ष संग्रह', 'Archived years'),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: archived
                        .map((s) => ListTile(
                              title: Text('${s.seasonYear}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              subtitle: Text(
                                  '${l10n.t('सुरुवातीची शिल्लक', 'Opening')} ${Formatters.rupees(s.openingBalance)}'),
                            ))
                        .toList(),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              _BiometricToggleCard(controller: controller),
              const SizedBox(height: 14),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.policy_outlined, color: AppTheme.wine),
                  title: Text(
                    l10n.t('Privacy Policy, Terms & Developer', 'Privacy Policy, Terms & Developer'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    l10n.t('अटी, गोपनीयता धोरण व संपर्क माहिती', 'Legal info, disclaimer & developer contact'),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => AboutLegalScreen(controller: controller)),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              if (AppConstants.enableTestingResetData && controller.isAdmin) ...[
                OutlinedButton.icon(
                  onPressed: () => _confirmClearAllData(context),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppTheme.bad),
                  ),
                  icon: const Icon(Icons.delete_forever_outlined, color: AppTheme.bad),
                  label: Text(
                    l10n.t('सर्व नोंदी Delete करा', 'Clear all entries'),
                    style: const TextStyle(color: AppTheme.bad),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              OutlinedButton.icon(
                onPressed: () async {
                  await controller.auth.signOut();
                  if (context.mounted) {
                    Navigator.popUntil(context, (r) => r.isFirst);
                  }
                },
                icon: const Icon(Icons.logout_rounded, color: AppTheme.bad),
                label: Text(l10n.logout,
                    style: const TextStyle(color: AppTheme.bad)),
              ),
            ],
          ),
          ),
        );
      },
    );
  }
}

class _BiometricToggleCard extends StatefulWidget {
  const _BiometricToggleCard({required this.controller});

  final AppController controller;

  @override
  State<_BiometricToggleCard> createState() => _BiometricToggleCardState();
}

class _BiometricToggleCardState extends State<_BiometricToggleCard> {
  bool _enabled = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final val = await BiometricService.isEnabled();
    if (mounted) {
      setState(() {
        _enabled = val;
        _loading = false;
      });
    }
  }

  Future<void> _toggle(bool nextValue) async {
    final l10n = widget.controller.l10n;
    if (!nextValue) {
      await BiometricService.setEnabled(false);
      if (mounted) setState(() => _enabled = false);
      return;
    }

    final supported = await BiometricService.isSupported();
    if (!supported) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.t(
                'या फोनवर Fingerprint / Face ID उपलब्ध नाही.',
                'Fingerprint / Face ID is not available on this device.',
              ),
            ),
          ),
        );
      }
      return;
    }

    final ok = await BiometricService.authenticate(
      reason: l10n.t(
        'बायोमेट्रिक लॉक चालू करण्यासाठी सत्यापित करा',
        'Verify to enable biometric app lock',
      ),
    );
    if (!ok) return;

    await BiometricService.setEnabled(true);
    if (mounted) {
      setState(() => _enabled = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.t(
              'बायोमेट्रिक लॉक चालू झाले!',
              'Biometric app lock enabled!',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.controller.l10n;
    return Card(
      child: SwitchListTile(
        secondary: const Icon(Icons.fingerprint_rounded, color: AppTheme.accent),
        title: Text(
          l10n.t('बायोमेट्रिक लॉक', 'Biometric lock'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          l10n.t('Fingerprint / Face ID / फोन PIN', 'Fingerprint / Face ID / Device PIN'),
          style: const TextStyle(fontSize: 12),
        ),
        value: _enabled,
        onChanged: _loading ? null : _toggle,
      ),
    );
  }
}
