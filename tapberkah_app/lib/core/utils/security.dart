import 'dart:convert';
import 'package:crypto/crypto.dart';

class SecurityUtils {
  static const String _appSalt = 'TapBerkah-Salt-v1-2026';

  static String hashPassword(String rawPassword, {String? phoneSalt}) {
    final payload = '$_appSalt:${phoneSalt ?? ''}:$rawPassword';
    final bytes = utf8.encode(payload);
    return sha256.convert(bytes).toString();
  }

  static bool verifyPassword(String rawPassword, String storedHash, {String? phoneSalt}) {
    return hashPassword(rawPassword, phoneSalt: phoneSalt) == storedHash;
  }

  static String normalizePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('62')) {
      return '0${digits.substring(2)}';
    }
    return digits;
  }
}
