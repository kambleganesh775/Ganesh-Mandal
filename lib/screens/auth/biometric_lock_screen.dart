import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../services/biometric_service.dart';
import '../../state/app_controller.dart';
import '../../widgets/brand_logo.dart';

/// Shown before HomeShell when the user has enabled Biometric App Lock in Settings.
class BiometricLockScreen extends StatefulWidget {
  const BiometricLockScreen({
    super.key,
    required this.controller,
    required this.onUnlocked,
  });

  final AppController controller;
  final VoidCallback onUnlocked;

  @override
  State<BiometricLockScreen> createState() => _BiometricLockScreenState();
}

class _BiometricLockScreenState extends State<BiometricLockScreen> {
  bool _checking = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _promptUnlock());
  }

  Future<void> _promptUnlock() async {
    if (_checking) return;
    final l10n = widget.controller.l10n;
    setState(() {
      _checking = true;
      _message = null;
    });
    final ok = await BiometricService.authenticate(
      reason: l10n.t(
        'अॅप उघडण्यासाठी Fingerprint किंवा Face ID वापरा',
        'Use Fingerprint or Face ID to unlock the app',
      ),
    );
    if (!mounted) return;
    if (ok) {
      widget.onUnlocked();
    } else {
      setState(() {
        _checking = false;
        _message = l10n.t(
          'अनलॉक रद्द झाले. कृपया पुन्हा प्रयत्न करा.',
          'Unlock cancelled. Please try again.',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.controller.l10n;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(26),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const BrandLogo(size: 76),
                      const SizedBox(height: 16),
                      const Icon(Icons.fingerprint_rounded, size: 52, color: AppTheme.accent),
                      const SizedBox(height: 12),
                      Text(
                        l10n.t('ॲप लॉक आहे', 'App Locked'),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.wine,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.t(
                          'पुढे जाण्यासाठी Fingerprint, Face ID किंवा फोन PIN वापरा.',
                          'Use your Fingerprint, Face ID, or device PIN to continue.',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppTheme.muted, fontSize: 13.5),
                      ),
                      if (_message != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _message!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppTheme.bad, fontSize: 12.5),
                        ),
                      ],
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _checking ? null : _promptUnlock,
                          icon: const Icon(Icons.lock_open_rounded),
                          label: Text(l10n.t('अनलॉक करा', 'Unlock')),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await BiometricService.setEnabled(false);
                            await widget.controller.auth.signOut();
                          },
                          icon: const Icon(Icons.logout_rounded, color: AppTheme.bad),
                          label: Text(l10n.logout, style: const TextStyle(color: AppTheme.bad)),
                        ),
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
