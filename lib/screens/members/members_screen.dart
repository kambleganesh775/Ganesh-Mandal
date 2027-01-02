import 'package:flutter/material.dart';

import '../../core/config/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../state/app_controller.dart';
import '../../widgets/state_views.dart';
import '../contributions/contributor_form_sheet.dart';

class MembersScreen extends StatelessWidget {
  const MembersScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final l10n = controller.l10n;
        final committee =
            controller.contributors.where((c) => c.isCommitteeMember).toList();
        return Scaffold(
          appBar: AppBar(
            title: Text(
                '${l10n.t('मंडळ सदस्य', 'Committee members')} (${committee.length})'),
            actions: [
              IconButton(
                tooltip: l10n.t('सदस्य जोडा', 'Add member'),
                icon: const Icon(Icons.person_add_outlined),
                onPressed: () => ContributorFormSheet.show(
                  context,
                  controller: controller,
                  defaultCommitteeMember: true,
                ),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: committee.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: EmptyStateView(
                      icon: Icons.groups_outlined,
                      message: l10n.t(
                          'अजून सदस्य नाहीत.', 'No committee members yet.'),
                      actionLabel: l10n.t('सदस्य जोडा', 'Add member'),
                      onAction: () => ContributorFormSheet.show(
                        context,
                        controller: controller,
                        defaultCommitteeMember: true,
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: committee.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final m = committee[i];
                    return Card(
                      child: ListTile(
                        onTap: () => ContributorFormSheet.show(
                          context,
                          controller: controller,
                          existing: m,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: AppTheme.soft,
                          child: Text(
                            Formatters.initialOf(
                                m.displayName(isEnglish: l10n.isEnglish)),
                            style: const TextStyle(
                                color: AppTheme.accent,
                                fontWeight: FontWeight.w700),
                          ),
                        ),
                        title: Text(
                          m.displayName(isEnglish: l10n.isEnglish),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          AppConstants.contributorCategoryLabel(
                            m.category,
                            isEnglish: l10n.isEnglish,
                            customLabel: m.categoryCustom,
                          ),
                          style: const TextStyle(
                              color: AppTheme.muted, fontSize: 12),
                        ),
                        trailing: Text(
                          '${Formatters.rupees(m.paidAmount)} / ${Formatters.rupees(m.expectedAmount)}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                      ),
                    );
                  },
                ),
        ),
        );
      },
    );
  }
}
