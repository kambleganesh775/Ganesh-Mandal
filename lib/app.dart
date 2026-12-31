import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/config/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/pending_approval_screen.dart';
import 'screens/shell/home_shell.dart';
import 'state/app_controller.dart';
import 'widgets/brand_logo.dart';

class MandalApp extends StatefulWidget {
  const MandalApp({super.key, required this.isConfigured});

  final bool isConfigured;

  @override
  State<MandalApp> createState() => _MandalAppState();
}

class _MandalAppState extends State<MandalApp> {
  AppController? _controller;

  @override
  void initState() {
    super.initState();
    if (widget.isConfigured) {
      _controller = AppController();
      if (_controller!.isSignedIn) {
        _controller!.initializeSignedInUser();
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isConfigured || _controller == null) {
      return MaterialApp(
        title: AppConstants.mandalNameEn,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const _MissingConfigScreen(),
      );
    }

    return ListenableBuilder(
      listenable: _controller!,
      builder: (context, _) {
        final ctrl = _controller!;
        return MaterialApp(
          title: ctrl.l10n.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          locale: Locale(ctrl.languageCode),
          supportedLocales: const [Locale('mr'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: !ctrl.isSignedIn
              ? LoginScreen(controller: ctrl)
              : (ctrl.isLoading && ctrl.profile == null)
                  ? const Scaffold(body: Center(child: CircularProgressIndicator()))
                  : ctrl.isApproved
                      ? HomeShell(controller: ctrl)
                      : PendingApprovalScreen(controller: ctrl),
        );
      },
    );
  }
}

class _MissingConfigScreen extends StatelessWidget {
  const _MissingConfigScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandLogo(size: 80),
                  const SizedBox(height: 18),
                  const Text(
                    'Supabase Configuration Required',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.wine),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Launch the app with your Supabase project URL and public anon key. '
                    'Never use the service_role key in the mobile app.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.muted, height: 1.5),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.soft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.line),
                    ),
                    child: const SelectableText(
                      'flutter run \\\n'
                      '  --dart-define=SUPABASE_URL=https://YOUR_REF.supabase.co \\\n'
                      '  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY',
                      style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          color: AppTheme.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
