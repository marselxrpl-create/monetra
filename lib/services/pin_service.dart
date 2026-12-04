import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Hashes and verifies the optional local app-lock PIN.
///
/// Monetra never stores the PIN itself, only a salted SHA-256 digest that lives
/// on the device.
class PinService {
  const PinService._();

  static const String _salt = 'monetra:local-lock:v1';

  static String hash(String pin) =>
      sha256.convert(utf8.encode('$_salt${pin.trim()}')).toString();

  static bool matches(String pin, String storedHash) => hash(pin) == storedHash;

  /// PIN must be 4-6 digits.
  static bool isValid(String pin) => RegExp(r'^\d{4,6}$').hasMatch(pin.trim());
}
