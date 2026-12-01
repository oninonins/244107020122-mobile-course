/// Kontrak pelaporan telemetry (Analytics & Crashlytics) yang terpisah dari
/// SDK Firebase agar lapisan presentation tetap steril dan mudah diuji dengan
/// fake di unit/widget test.
abstract class TelemetryReporter {
  /// Mencatat event penggunaan yang tidak mengandung data sensitif/pribadi.
  Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
  });

  /// Mengirim laporan error non-fatal untuk pemantauan kualitas rilis.
  Future<void> recordNonFatal(Object error, StackTrace stack, {String? reason});

  /// Memicu crash fatal buatan. HANYA boleh dipanggil pada build/perangkat uji
  /// untuk memverifikasi alur pelaporan Crashlytics.
  void triggerTestCrash();
}

final _validEventNamePattern = RegExp(r'^[a-z][a-z0-9_]{0,39}$');

const _sensitiveKeyFragments = <String>[
  'email',
  'token',
  'password',
  'passwd',
  'secret',
  'authorization',
  'auth',
  'cookie',
  'credential',
  'phone',
  'nim',
  'nik',
  'uid',
  'user_id',
  'userid',
  'session',
  'bearer',
];

final _emailLikePattern = RegExp(r'[^\s@]+@[^\s@]+\.[^\s@]+');

/// Memvalidasi nama event agar sesuai aturan Firebase Analytics: diawali huruf
/// kecil, hanya huruf kecil/angka/garis bawah, maksimal 40 karakter.
bool isValidAnalyticsEventName(String name) =>
    _validEventNamePattern.hasMatch(name);

/// Menyaring parameter telemetry agar kredensial, email, token, atau pengenal
/// pribadi tidak pernah terkirim ke layanan monitoring.
///
/// Nilai selain `String` dan `num` dikonversi aman (`bool` menjadi `'true'`/
/// `'false'`) karena Firebase Analytics hanya menerima `String` dan `num`.
Map<String, Object> sanitizeTelemetryParameters(
  Map<String, Object>? parameters,
) {
  if (parameters == null || parameters.isEmpty) return const {};

  final sanitized = <String, Object>{};
  for (final entry in parameters.entries) {
    final normalizedKey = entry.key.trim().toLowerCase();
    if (normalizedKey.isEmpty) continue;
    if (_isSensitiveKey(normalizedKey)) continue;

    final value = entry.value;
    if (value is num) {
      sanitized[entry.key] = value;
    } else if (value is bool) {
      sanitized[entry.key] = value ? 'true' : 'false';
    } else if (value is String) {
      if (_isSensitiveValue(value)) continue;
      sanitized[entry.key] = value;
    }
  }
  return Map<String, Object>.unmodifiable(sanitized);
}

bool _isSensitiveKey(String normalizedKey) {
  for (final fragment in _sensitiveKeyFragments) {
    if (normalizedKey.contains(fragment)) return true;
  }
  return false;
}

bool _isSensitiveValue(String value) {
  final trimmed = value.trim();
  if (_emailLikePattern.hasMatch(trimmed)) return true;
  final lower = trimmed.toLowerCase();
  if (lower.startsWith('bearer ') || trimmed.startsWith('eyJ')) return true;
  return false;
}
