# Minggu 14 — Deployment dan Monitoring

Project yang dikembangkan: [`campus_notify`](../11-week-11-performance-optimization/campus_notify) (melanjutkan baseline Minggu 11–13).

Laporan rilis beta lengkap ada di [`docs/release-report.md`](docs/release-report.md).

## Ringkasan Implementasi

1. **Kandidat rilis `1.2.0+3`**:
   - Versi di `pubspec.yaml` dinaikkan dari `1.1.0+2` menjadi `1.2.0+3`.
   - Konfigurasi release signing di `android/app/build.gradle.kts` mendukung `android/key.properties` (upload keystore lokal yang di-gitignore) dengan fallback aman ke `debug` signing untuk runner CI.
   - Artefak `app-release.aab` (`51.6 MB`, SHA-256 tercatat di laporan rilis) berhasil dibangun dan ditandatangani.
2. **Firebase Crashlytics & Firebase Analytics**:
   - Ditambahkan paket `firebase_crashlytics` dan `firebase_analytics` beserta plugin Gradle `com.google.firebase.crashlytics`.
   - Dipisahkan melalui kontrak domain `TelemetryReporter` + fungsi sanitasi `sanitizeTelemetryParameters` (`lib/features/monitoring/`), implementasi Firebase di `data/`, dan provider Riverpod di `presentation/` sehingga widget tidak mengimpor SDK Firebase secara langsung.
   - Error handler global (`FlutterError.onError` dan `PlatformDispatcher.instance.onError`) dipasang di `main.dart` tepat setelah `Firebase.initializeApp()`.
   - Kartu `Debug Telemetry (Beta)` terisolasi (`RepaintBoundary`) ditambahkan di `HomePage` untuk memicu event `beta_feedback_sent`, non-fatal error, dan uji crash fatal berkonfirmasi tanpa memicu rebuild kartu sesi.
3. **Distribusi privat**:
   - Memakai **Firebase App Distribution** karena akses akun Google Play Console tidak tersedia; keterbatasan dan langkah verifikasi perangkat dicatat secara transparan di [`docs/release-report.md`](docs/release-report.md).
4. **Gerbang build debug**:
   - Kartu `Debug Telemetry (Beta)` dan tombol uji crash dibatasi flag `TELEMETRY_DEBUG` (`lib/features/monitoring/telemetry_debug.dart`). Build rilis biasa tidak membawa tombol crash; build beta verifikasi memakai `--dart-define=TELEMETRY_DEBUG=true`.

## Perintah Pemeriksaan Lokal

Jalankan dari direktori `11-week-11-performance-optimization/campus_notify`:

```bash
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --fatal-infos
flutter test --coverage
flutter build appbundle --release --dart-define=TELEMETRY_DEBUG=true
flutter build apk --release --dart-define=TELEMETRY_DEBUG=true
```

### Hasil Pemeriksaan Terakhir

- `dart format --output=none --set-exit-if-changed lib test integration_test`: lulus (50 file, 0 perubahan).
- `flutter analyze --fatal-infos`: lulus (`No issues found!`).
- `flutter test --coverage`: lulus (**90/90 test**, termasuk 9 test baru untuk sanitasi telemetry, kartu debug telemetry, dan isolasi rebuild `_SessionCards`).
- `flutter build appbundle --release --dart-define=TELEMETRY_DEBUG=true`: lulus (`51.6 MB`, ditandatangani dengan upload keystore lokal; SHA-256 di laporan rilis).
- `flutter build apk --release --dart-define=TELEMETRY_DEBUG=true`: lulus (`51.7 MB`, ditandatangani dengan upload keystore lokal; SHA-256 di laporan rilis).

## Refleksi

### Bukti apa yang diperlukan sebelum memperluas distribusi beta?

Minimal lima bukti objektif: (1) commit kandidat lulus penuh gerbang CI (`dart format`, `flutter analyze --fatal-infos`, dan seluruh unit/widget test), (2) artefak rilis (`AAB`/`APK`) dibangun bersih dan ditandatangani dengan release keystore yang terlindungi, (3) bukti instalasi dan pengujian alur utama pada perangkat Android nyata oleh tester terundang, (4) verifikasi di dashboard Crashlytics & Analytics bahwa versi/build benar, event non-sensitif terekam, dan laporan error muncul dengan stack trace terbaca tanpa kebocoran PII, serta (5) tidak ada crash atau regresi kritis pada alur inti (login, daftar & pencarian pengumuman, notifikasi).

### Bagaimana Anda memutuskan untuk menahan atau melanjutkan rilis?

Keputusan diambil berbasis bukti, bukan asumsi: bandingkan tingkat *crash-free users/sessions*, jumlah pengguna terdampak, tingkat keparahan isu, dan hasil reproduksi pada perangkat. Jika ditemukan crash pada alur utama, kegagalan autentikasi/navigasi, atau kebocoran data sensitif ke log/telemetry, distribusi harus **ditahan** atau di-**rollback** pada track uji, lalu akar masalah direproduksi dengan stack trace dan diperbaiki pada build number berikutnya. Rilis hanya **dilanjutkan** bila seluruh temuan prioritas tinggi terselesaikan, terverifikasi pada build baru, dan bukti uji perangkat tercatat.

### Data apa yang tidak perlu dikirim ke layanan monitoring?

Seluruh data pribadi (PII) dan kredensial tidak boleh dikirim ke Analytics, Crashlytics, maupun AI: email pengguna, NIM/NIK, nomor telepon, isi formulir bebas, kata sandi, access/refresh token, token FCM mentah, header `Authorization`, kunci API privat, URL internal sensitif, serta payload mentah yang berisi informasi personal. Layanan monitoring cukup menerima nama aksi/event terstruktur (mis. `beta_feedback_sent`), nama layar (`screen_name`), target fitur, versi/build aplikasi, jenis perangkat/OS, dan stack trace error.
