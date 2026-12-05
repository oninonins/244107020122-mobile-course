import 'package:flutter/foundation.dart';

/// Menentukan apakah kartu Debug Telemetry dan tombol uji crash ikut dibangun.
///
/// Default `false` pada build rilis. Aktifkan hanya untuk build beta yang
/// memang dipakai memverifikasi Analytics dan Crashlytics:
///
/// ```bash
/// flutter build apk --release --dart-define=TELEMETRY_DEBUG=true
/// ```
///
/// Build debug tetap menampilkan kartu ini agar alur verifikasi mudah diuji
/// tanpa flag tambahan. Tanpa flag, build rilis tidak membawa tombol yang bisa
/// memicu crash fatal buatan.
const bool telemetryDebugEnabled =
    bool.fromEnvironment('TELEMETRY_DEBUG') || kDebugMode;
