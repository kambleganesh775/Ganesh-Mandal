import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/error_formatter.dart';
import '../../core/utils/validators.dart';
import '../../state/app_controller.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  bool _submitting = false;
  String? _error;
  String? _success;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
      _success = null;
    });
    try {
      await widget.controller.auth.resetPassword(_emailCtrl.text);
      if (mounted) {
        setState(() {
          _success = widget.controller.l10n.t(
            'पासवर्ड रीसेट लिंक तुमच्या ईमेलवर पाठवली आहे.',
            'Password reset link has been sent to your email.',
          );
        });
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = ErrorFormatter.friendly(e, isEnglish: widget.controller.l10n.isEnglish));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.controller.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('पासवर्ड रीसेट', 'Reset password'))),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.t(
                    'तुमचा नोंदणीकृत ईमेल पत्ता टाका. आम्ही पासवर्ड रीसेट लिंक पाठवू.',
                    'Enter your registered email address. We will send a password reset link.',
                  ),
                  style: const TextStyle(color: AppTheme.muted),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration:
                      InputDecoration(labelText: l10n.t('ईमेल', 'Email')),
                  validator: (v) =>
                      Validators.email(v, isEnglish: l10n.isEnglish),
                ),
                const SizedBox(height: 16),
                if (_error != null) ...[
                  Text(_error!,
                      style:
                          const TextStyle(color: AppTheme.bad, fontSize: 13)),
                  const SizedBox(height: 10),
                ],
                if (_success != null) ...[
                  Text(_success!,
                      style:
                          const TextStyle(color: AppTheme.good, fontSize: 13)),
                  const SizedBox(height: 10),
                ],
                ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Text(l10n.t('रीसेट लिंक पाठवा', 'Send reset link')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
