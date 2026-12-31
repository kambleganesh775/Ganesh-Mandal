import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../state/app_controller.dart';
import 'upi_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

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
    if (ok != true) return;
    final year = int.tryParse(yearCtrl.text.trim());
    final opening = int.tryParse(openingCtrl.text.trim()) ?? 0;
    if (year == null || year <= currentYear) return;

    try {
      await controller.seasonsService.startNewSeason(
        newYear: year,
        openingBalance: opening,
      );
      await controller.refreshAll();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = controller.l10n;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final archived = controller.seasons.where((s) => !s.isActive).toList();
        return Scaffold(
          appBar: AppBar(title: Text(l10n.navSettings)),
          body: ListView(
            padding: const EdgeInsets.all(16),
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(l10n.t('अॅपची भाषा', 'App language'),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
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
              const SizedBox(height: 22),
              OutlinedButton.icon(
                onPressed: () async {
                  await controller.auth.signOut();
                  if (context.mounted)
                    Navigator.popUntil(context, (r) => r.isFirst);
                },
                icon: const Icon(Icons.logout_rounded, color: AppTheme.bad),
                label: Text(l10n.logout,
                    style: const TextStyle(color: AppTheme.bad)),
              ),
            ],
          ),
        );
      },
    );
  }
}
