import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/error_formatter.dart';
import '../../core/utils/validators.dart';
import '../../state/app_controller.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _submitting = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
      _info = null;
    });
    try {
      final res = await widget.controller.auth.signUp(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
        fullName: _nameCtrl.text,
        phone: Validators.normalizePhone(_phoneCtrl.text),
      );
      if (res.session != null) {
        await widget.controller.initializeSignedInUser();
        if (mounted) Navigator.pop(context);
      } else {
        setState(() {
          _info = widget.controller.l10n.t(
            'खाते तयार झाले. कृपया ईमेलवरील पुष्टीकरण लिंक उघडून नंतर लॉगिन करा.',
            'Account created. Please confirm your email address, then sign in.',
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
      appBar:
          AppBar(title: Text(l10n.t('नवीन खाते तयार करा', 'Create account'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                      labelText: l10n.t('पूर्ण नाव', 'Full name')),
                  validator: (v) => Validators.requiredText(
                    v,
                    message:
                        l10n.t('कृपया नाव लिहा.', 'Please enter your name.'),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.t('मोबाइल (ऐच्छिक)', 'Mobile (optional)'),
                  ),
                  validator: (v) =>
                      Validators.optionalPhone(v, isEnglish: l10n.isEnglish),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration:
                      InputDecoration(labelText: l10n.t('ईमेल', 'Email')),
                  validator: (v) =>
                      Validators.email(v, isEnglish: l10n.isEnglish),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  decoration:
                      InputDecoration(labelText: l10n.t('पासवर्ड', 'Password')),
                  validator: (v) =>
                      Validators.password(v, isEnglish: l10n.isEnglish),
                ),
                const SizedBox(height: 16),
                if (_error != null) ...[
                  Text(_error!,
                      style:
                          const TextStyle(color: AppTheme.bad, fontSize: 13)),
                  const SizedBox(height: 12),
                ],
                if (_info != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.good.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(_info!,
                        style: const TextStyle(
                            color: AppTheme.good, fontSize: 13)),
                  ),
                  const SizedBox(height: 12),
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
                      : Text(l10n.t('नोंदणी करा', 'Sign up')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
