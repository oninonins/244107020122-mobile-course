import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

final _bearerPattern = RegExp(
  r'Bearer\s+[A-Za-z0-9\-._~+/]+=*',
  caseSensitive: false,
);
final _jwtPattern = RegExp(
  r'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]*',
);
final _emailPattern = RegExp(r'[^\s@]+@[^\s@]+\.[^\s@]+');
final _secretKeyValuePattern = RegExp(
  r'''((?:access_?token|refresh_?token|fcm_?token|token|password|passwd|secret|api_?key)\s*[:=]\s*)([^\s,;'"}\]]+)''',
  caseSensitive: false,
);

/// Menyamarkan kredensial, token, JWT, dan alamat email pada pesan log agar
/// data sensitif tidak pernah bocor ke logcat atau laporan error.
String redactSensitiveLog(String message) {
  var result = message;
  result = result.replaceAll(_bearerPattern, 'Bearer [REDACTED]');
  result = result.replaceAll(_jwtPattern, '[REDACTED_JWT]');
  result = result.replaceAll(_emailPattern, '[REDACTED_EMAIL]');
  result = result.replaceAllMapped(
    _secretKeyValuePattern,
    (match) => '${match.group(1)}[REDACTED]',
  );
  return result;
}

/// Mencatat log diagnostik hanya saat `kDebugMode` aktif dengan isi yang sudah
/// disamarkan melalui [redactSensitiveLog].
///
/// Pada build release, fungsi ini tidak menulis apa pun ke log sistem.
void secureDebugLog(String message, {String name = 'campus_notify'}) {
  if (!kDebugMode) return;
  developer.log(redactSensitiveLog(message), name: name);
}
