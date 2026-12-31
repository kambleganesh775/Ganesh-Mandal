import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../state/app_controller.dart';
import '../../widgets/state_views.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = controller.l10n;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final items = controller.history;
        return Scaffold(
          appBar:
              AppBar(title: Text(l10n.t('बदलांचा इतिहास', 'Change history'))),
          body: items.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: EmptyStateView(
                      icon: Icons.history_rounded,
                      message: l10n.t(
                          'अजून बदल केलेले नाहीत.', 'No changes recorded yet.'),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final h = items[i];
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${h.kind.toUpperCase()}${h.receiptNumber.isNotEmpty ? ' · ${h.receiptNumber}' : ''}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.wine),
                            ),
                            Text(
                              Formatters.shortDate(h.changedAt),
                              style: const TextStyle(
                                  color: AppTheme.muted, fontSize: 12),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${l10n.t('आधी', 'Before')}: ${h.beforeSnapshot}',
                              style: const TextStyle(
                                  fontSize: 12, color: AppTheme.bad),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${l10n.t('नंतर', 'After')}: ${h.afterSnapshot}',
                              style: const TextStyle(
                                  fontSize: 12, color: AppTheme.good),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
