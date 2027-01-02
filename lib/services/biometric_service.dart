import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Optional local Fingerprint / Face ID / Device PIN app lock.
/// Does NOT modify Supabase Auth or store any passwords locally.
class BiometricService {
  BiometricService._();

  static const String _prefKey = 'biometric_lock_enabled';
  static const String _promptPrefix = 'biometric_prompt_shown_';
  static final LocalAuthentication _auth = LocalAuthentication();

  static Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefKey) ?? false;
  }

  static Future<void> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey, enabled);
  }

  static Future<bool> hasPrompted(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$_promptPrefix$userId') ?? false;
  }

  static Future<void> markPrompted(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$_promptPrefix$userId', true);
  }

  static Future<bool> isSupported() async {
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      return supported || canCheck;
    } on PlatformException {
      return false;
    }
  }

  static Future<bool> authenticate({required String reason}) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: false, // Allows device PIN/pattern fallback
          stickyAuth: true,
        ),
      );
    } on PlatformException {
      return false;
    }
  }
}
