import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../state/app_controller.dart';
import '../../widgets/brand_logo.dart';

/// Shown to authenticated users whose account is still awaiting Admin approval or has been rejected.
class PendingApprovalScreen extends StatelessWidget {
  const PendingApprovalScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = controller.l10n;
    final profile = controller.profile;
    final hasLoadError = profile == null && controller.errorMessage != null;
    final isRejected = profile?.isRejected ?? false;
    final email = controller.auth.currentUser?.email ?? '';

    final IconData icon = hasLoadError
        ? Icons.wifi_off_rounded
        : (isRejected ? Icons.block_rounded : Icons.hourglass_top_rounded);
    final Color accentColor = hasLoadError
        ? AppTheme.accent
        : (isRejected ? AppTheme.bad : AppTheme.accent);
    final String titleText = hasLoadError
        ? l10n.t('इंटरनेट कनेक्शन नाही', 'No Internet Connection')
        : isRejected
            ? l10n.t('प्रवेश नाकारला आहे', 'Access Restricted')
            : l10n.t('ॲडमिनच्या मंजुरीची प्रतीक्षा', 'Waiting for Admin Approval');
    final String bodyText = hasLoadError
        ? controller.errorMessage!
        : isRejected
            ? l10n.t(
                'तुमचे खाते सध्या बंद किंवा नाकारलेले आहे. कृपया मंडळ ॲडमिनशी संपर्क साधा.',
                'Your account is currently disabled or rejected. Please contact the Mandal admin.',
              )
            : l10n.t(
                'तुमचे खाते तयार झाले आहे. सुरक्षेसाठी ॲडमिनने तुमचे खाते मंजूर (Approve) करून permissions दिल्यावरच तुम्हाला मंडळ डेटा दिसेल.',
                'Your account has been created. For security, you can access Mandal records only after the admin approves your account and assigns permissions.',
              );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const BrandLogo(size: 76),
                      const SizedBox(height: 16),
                      Icon(icon, size: 46, color: accentColor),
                      const SizedBox(height: 12),
                      Text(
                        titleText,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: isRejected ? AppTheme.bad : AppTheme.wine,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        bodyText,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppTheme.muted, height: 1.5, fontSize: 13.5),
                      ),
                      if (email.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppTheme.soft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            email,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.ink,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                      if (!hasLoadError && controller.errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.bad.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            controller.errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppTheme.bad, fontSize: 12),
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                      if (!isRejected) ...[
                        ElevatedButton.icon(
                          onPressed: controller.isLoading ? null : controller.refreshProfileAndAccess,
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(
                            controller.isLoading
                                ? l10n.t('तपासत आहे…', 'Checking…')
                                : hasLoadError
                                    ? l10n.retry
                                    : l10n.t('स्थिती पुन्हा तपासा', 'Check approval status'),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      OutlinedButton.icon(
                        onPressed: () => controller.auth.signOut(),
                        icon: const Icon(Icons.logout_rounded, color: AppTheme.bad),
                        label: Text(l10n.logout, style: const TextStyle(color: AppTheme.bad)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
