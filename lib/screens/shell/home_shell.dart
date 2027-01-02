import 'package:flutter/material.dart';

import '../../core/config/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/error_formatter.dart';
import '../../core/utils/formatters.dart';
import '../../services/biometric_service.dart';
import '../../state/app_controller.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/state_views.dart';
import '../contributions/contributions_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../expenses/expenses_screen.dart';
import '../receipts/receipts_screen.dart';
import '../tools/settings_screen.dart';
import '../tools/tools_screen.dart';

/// Responsive shell with bottom navigation on mobile and NavigationRail on tablets.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybePromptBiometric());
  }

  Future<void> _maybePromptBiometric() async {
    final userId = widget.controller.auth.currentUser?.id;
    if (userId == null || userId.isEmpty) return;

    final supported = await BiometricService.isSupported();
    if (!supported) return;

    final enabled = await BiometricService.isEnabled();
    if (enabled) return;

    final prompted = await BiometricService.hasPrompted(userId);
    if (prompted || !mounted) return;

    final l10n = widget.controller.l10n;
    final enable = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.fingerprint_rounded,
          color: AppTheme.accent,
          size: 40,
        ),
        title: Text(
          l10n.t('बायोमेट्रिक लॉक चालू करायचे का?', 'Enable biometric lock?'),
          textAlign: TextAlign.center,
        ),
        content: Text(
          l10n.t(
            'पुढील वेळी ॲप उघडताना Fingerprint / Face ID / फोन PIN ने सुरक्षित आणि जलद अनलॉक करता येईल. हे तुम्ही सेटिंग्जमधून कधीही बदलू शकता.',
            'Unlock the app faster and securely with Fingerprint / Face ID / Device PIN next time. You can change this anytime in Settings.',
          ),
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.t('नंतर', 'Not now')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.t('चालू करा', 'Enable')),
          ),
        ],
      ),
    );

    await BiometricService.markPrompted(userId);
    if (enable != true || !mounted) return;

    final ok = await BiometricService.authenticate(
      reason: l10n.t(
        'बायोमेट्रिक लॉक चालू करण्यासाठी सत्यापित करा',
        'Verify to enable biometric app lock',
      ),
    );
    if (!ok || !mounted) return;

    await BiometricService.setEnabled(true);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.t('बायोमेट्रिक लॉक चालू झाले!', 'Biometric app lock enabled!'),
          ),
        ),
      );
    }
  }

  void _goTo(int index) {
    if (index >= 0 && index < 5) {
      setState(() => _selectedIndex = index);
    }
  }

  Future<void> _createFirstSeasonDialog() async {
    final l10n = widget.controller.l10n;
    final yearCtrl = TextEditingController(text: '${DateTime.now().year}');
    final openingCtrl = TextEditingController(text: '0');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.t('नवीन उत्सव वर्ष सुरू करा', 'Start festival year')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: yearCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                  labelText: l10n.t('उत्सव वर्ष', 'Festival year')),
            ),
            const SizedBox(height: 12),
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

    if (confirmed != true) return;
    final year = int.tryParse(yearCtrl.text.trim());
    final opening = int.tryParse(openingCtrl.text.trim()) ?? 0;
    if (year == null || year < 2000 || year > 9999) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(l10n.t('योग्य वर्ष लिहा (2000-9999).',
                  'Enter a valid year (2000-9999).'))),
        );
      }
      return;
    }

    try {
      await widget.controller.seasonsService.createInitialSeason(
        seasonYear: year,
        openingBalance: opening,
      );
      await widget.controller.refreshAll();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(ErrorFormatter.friendly(e, isEnglish: l10n.isEnglish))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final l10n = ctrl.l10n;
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    final pages = [
      DashboardScreen(controller: ctrl, onNavigateTab: _goTo),
      ContributionsScreen(controller: ctrl),
      ExpensesScreen(controller: ctrl),
      ReceiptsScreen(controller: ctrl),
      ToolsScreen(controller: ctrl),
    ];

    final destinations = [
      NavigationDestination(
        icon: const Icon(Icons.home_outlined),
        selectedIcon: const Icon(Icons.home_rounded),
        label: l10n.navHome,
      ),
      NavigationDestination(
        icon: const Icon(Icons.volunteer_activism_outlined),
        selectedIcon: const Icon(Icons.volunteer_activism),
        label: l10n.navCollect,
      ),
      NavigationDestination(
        icon: const Icon(Icons.account_balance_wallet_outlined),
        selectedIcon: const Icon(Icons.account_balance_wallet),
        label: l10n.navExpenses,
      ),
      NavigationDestination(
        icon: const Icon(Icons.receipt_long_outlined),
        selectedIcon: const Icon(Icons.receipt_long),
        label: l10n.navReceipts,
      ),
      NavigationDestination(
        icon: const Icon(Icons.grid_view_outlined),
        selectedIcon: const Icon(Icons.grid_view_rounded),
        label: l10n.navTools,
      ),
    ];

    Widget bodyContent;
    if (ctrl.isLoading && ctrl.activeSeason == null) {
      bodyContent = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppTheme.accent),
            const SizedBox(height: 12),
            Text(l10n.loading, style: const TextStyle(color: AppTheme.muted)),
          ],
        ),
      );
    } else if (ctrl.errorMessage != null && ctrl.activeSeason == null) {
      bodyContent = Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ErrorStateView(
            message: ctrl.errorMessage!,
            retryLabel: l10n.retry,
            onRetry: ctrl.refreshAll,
          ),
        ),
      );
    } else if (ctrl.activeSeason == null) {
      bodyContent = Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: EmptyStateView(
            icon: Icons.calendar_today_outlined,
            message: l10n.t(
              'अजून कोणतेही उत्सव वर्ष तयार केलेले नाही.\nनोंदी सुरू करण्यासाठी पहिले उत्सव वर्ष तयार करा.',
              'No festival year found in the database.\nCreate your first festival year to begin.',
            ),
            actionLabel: l10n.t('उत्सव वर्ष तयार करा', 'Create festival year'),
            onAction: _createFirstSeasonDialog,
          ),
        ),
      );
    } else {
      bodyContent = IndexedStack(index: _selectedIndex, children: pages);
    }

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 12,
        title: Row(
          children: [
            const BrandLogo(size: 40),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.appName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      ctrl.activeSeason != null
                          ? '${l10n.t('उत्सव', 'Festival')} ${Formatters.seasonYearLabel(ctrl.activeSeason!.seasonYear, isEnglish: l10n.isEnglish)} · ${l10n.t('रजि. क्र. ${AppConstants.mandalRegMr}', 'Reg. ${AppConstants.mandalRegEn}')}'
                          : l10n.t('रजि. क्र. ${AppConstants.mandalRegMr}',
                              'Reg. No. ${AppConstants.mandalRegEn}'),
                      maxLines: 1,
                      style: TextStyle(
                          fontSize: 10.5,
                          color: Colors.white.withValues(alpha: 0.82)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 36),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () => ctrl.setLanguage(ctrl.isEnglish ? 'mr' : 'en'),
            child: Text(
              ctrl.isEnglish ? 'मराठी' : 'EN',
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
          IconButton(
            tooltip: l10n.navSettings,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.person_outline),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => SettingsScreen(controller: ctrl)),
              );
            },
          ),
        ],
      ),
      body: isWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _goTo,
                  labelType: NavigationRailLabelType.all,
                  destinations: destinations
                      .map((d) => NavigationRailDestination(
                            icon: d.icon,
                            selectedIcon: d.selectedIcon,
                            label: Text(d.label),
                          ))
                      .toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: bodyContent),
              ],
            )
          : bodyContent,
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _goTo,
              destinations: destinations,
            ),
    );
  }
}
