# Security Review & Hardening — Campus Notify (Minggu 15)

## 1. Inventaris Aplikasi yang Diaudit

- **Kode sumber:** `11-week-11-performance-optimization/campus_notify/lib/` (Clean Architecture: `auth`, `announcements`, `notifications`, `monitoring`).
- **Konfigurasi platform:** `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/kotlin/com/example/campus_notify/MainActivity.kt`, `android/app/build.gradle.kts`, dan `.github/workflows/ci.yml`.
- **Endpoint API:** `POST /devices` (registrasi token FCM dengan header `Authorization: Bearer <access>`), dikonfigurasi melalui `API_BASE_URL` (default `https://example-campus-api.test`).
- **Penyimpanan lokal:** `SecureTokenStore` di atas `flutter_secure_storage` (`^11.2.0`) untuk `access_token` dan `refresh_token`. Tidak menggunakan `SharedPreferences` atau file JSON lokal untuk kredensial.
- **Permission Android (`AndroidManifest.xml`):** hanya `POST_NOTIFICATIONS` dan `VIBRATE`; satu komponen `exported="true"` (`MainActivity` sebagai launcher).

## 2. Hasil Pemindaian Statis & Audit Dependensi

### Pemindaian Pola Sensitif di `lib/`
Perintah pemindaian terhadap pola `(debugPrint|print\(|http://|https://|api_key|secret|password|token)` menghasilkan:
- **True positive:**
  - `debugPrint(...)` tanpa guard `kDebugMode` di `main.dart:138`, `firebase_push_repository.dart:52`, dan `firebase_telemetry_reporter.dart:34,47,65,72`.
  - `baseUrl` tetap di `api_client.dart:31` tanpa `String.fromEnvironment` dan tanpa validasi HTTPS.
- **False positive (diverifikasi manual):**
  - Kemunculan kata `password` pada `login.dart`, `login_page.dart`, `auth_repository.dart`, `mock_auth_repository.dart` adalah nama parameter/validator form, bukan password hardcoded.
  - Kemunculan `secret`/`password`/`token` di `telemetry_reporter.dart` adalah daftar blokir (*denylist*) untuk menyaring parameter sensitif.
  - Tidak ditemukan API key rahasia atau `http://` cleartext yang tertanam di kode produksi `lib/`.

### Audit Rantai Pasok (`flutter pub outdated` & `flutter pub deps --style=compact`)
Dijalankan pada Dart SDK `3.13.4` / Flutter SDK `3.47.5` (`campus_notify 1.2.0+3`):
- **Paket keamanan inti mutakhir:** `flutter_secure_storage 11.2.0`, `dio 5.11.1`, dan `flutter_lints 6.0.0` sudah pada versi terbaru.
- **Paket yang memiliki pembaruan tersedia (8 direct dependencies):**
  - Pembaruan minor/patch dalam constraint saat ini: `firebase_messaging` (`16.7.0 → 16.7.1`), `flutter_local_notifications` (`22.3.1 → 22.3.3`), `flutter_riverpod` (`3.4.3 → 3.5.0`), `go_router` (`18.0.2 → 18.2.0`).
  - Pembaruan major (breaking change, memerlukan evaluasi kompatibilitas Gradle/KGP): `firebase_core` (`4.15.2 → 5.2.0`), `firebase_crashlytics` (`5.4.1 → 6.1.0`), `firebase_analytics` (`12.6.1 → 13.1.0`), `cupertino_icons` (`1.0.9 → 2.0.0`).
- **Keputusan:** Versi tetap dikunci di `pubspec.lock` selama rilis beta ini agar stabilitas terjamin; pembaruan major paket Firebase dijadwalkan pada siklus pemeliharaan berikutnya (sekaligus mengatasi peringatan KGP).

---

## 3. Daftar Temuan & Perbaikan Hardening (`SEC-001` – `SEC-005`)

| ID | OWASP | Temuan | Bukti Sebelum Perbaikan | Dampak | Kemungkinan | Severity | Mitigasi & Bukti Sesudah | Status |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `SEC-001` | M8, M5 | `AndroidManifest.xml` tidak menonaktifkan Auto Backup dan cleartext traffic serta belum memasang `network_security_config`. | `android/app/src/main/AndroidManifest.xml` baris 8–11 tidak memiliki `allowBackup="false"`, `usesCleartextTraffic="false"`, maupun `networkSecurityConfig`. | Data aplikasi berisiko ikut tercadangkan melalui backup Android; lalu lintas HTTP/CA user-installed tidak diblokir di tingkat OS. | Sedang | **Tinggi** | Ditambahkan `android:allowBackup="false"`, `android:usesCleartextTraffic="false"`, `android:networkSecurityConfig="@xml/network_security_config"`, dan file baru `android/app/src/main/res/xml/network_security_config.xml` (`cleartextTrafficPermitted="false"`, hanya `<certificates src="system" />`). | **Diperbaiki** |
| `SEC-002` | M5, M1 | `api_client.dart` menanamkan `baseUrl` tetap tanpa `String.fromEnvironment`, tidak menolak `http://`, dan belum menyediakan *certificate pinning*. | `lib/features/auth/data/api_client.dart` baris 31: `String baseUrl = 'https://example-campus-api.test'` tanpa validasi skema dan tanpa `SecurityContext`. | Salah konfigurasi environment bisa mengirim header `Authorization: Bearer` lewat HTTP cleartext; tidak ada opsi pertahanan berlapis terhadap MITM. | Sedang | **Tinggi** | Ditambahkan `defaultApiBaseUrl = String.fromEnvironment('API_BASE_URL', ...)`, fungsi `validateSecureBaseUrl()` yang melempar `ArgumentError` untuk non-HTTPS, dan `configurePinnedHttpAdapter()` dengan `SecurityContext(withTrustedRoots: false)` serta `badCertificateCallback = (_, _, _) => false`. Diverifikasi oleh 5 test di `test/security/security_hardening_test.dart`. | **Diperbaiki** |
| `SEC-003` | M6 | `debugPrint` dipanggil tanpa guard `kDebugMode` dan tanpa redaksi (termasuk mencetak `title` notifikasi FCM di background). | `main.dart:138`, `firebase_push_repository.dart:52` (`title=${message.notification?.title}`), `firebase_telemetry_reporter.dart:34,47,65,72`. | Informasi pesan notifikasi atau detail error/token berpotensi tertulis ke logcat pada build release. | Sedang | **Sedang** | Dibuat `lib/core/secure_logger.dart` (`redactSensitiveLog` + `secureDebugLog` hanya saat `kDebugMode`); seluruh `debugPrint` mentah di `lib/` diganti dan `title` notifikasi dihapus dari log background. Diverifikasi oleh 2 unit test redaksi di `security_hardening_test.dart`. | **Diperbaiki** |
| `SEC-004` | M6, M8 | `MainActivity.kt` belum mengaktifkan `FLAG_SECURE` untuk build release. | `android/app/src/main/kotlin/com/example/campus_notify/MainActivity.kt` hanya berisi `class MainActivity : FlutterActivity()`. | Layar login/sesi dapat tertangkap pada *Recents thumbnail* Android atau tangkapan layar pada build produksi. | Sedang | **Sedang** | Ditambahkan override `onCreate` pada `MainActivity.kt` yang memasang `WindowManager.LayoutParams.FLAG_SECURE` otomatis ketika `(applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) == 0` (aktif di release, tetap memungkinkan screenshot demo di debug). | **Diperbaiki** |
| `SEC-005` | M7 | Build release di CI (`.github/workflows/ci.yml`) tidak memakai `--obfuscate --split-debug-info`. | `.github/workflows/ci.yml` baris 184 & 188 hanya menjalankan `flutter build apk --release` dan `flutter build appbundle --release`. | Simbol kelas/fungsi Dart pada binary release lebih mudah dibaca saat *reverse engineering*. | Sedang | **Sedang** | Diperbarui kedua langkah build di `.github/workflows/ci.yml` menggunakan `--obfuscate --split-debug-info=build/symbols`. | **Diperbaiki** |

---

## 4. AI Challenge: Review Keamanan dengan Verifikasi & Refactoring

### Prompt yang Digunakan (Konteks Tersamarkan)
```text
Peran: reviewer keamanan aplikasi mobile.
Konteks: aplikasi Flutter (Campus Notify), autentikasi token (flutter_secure_storage),
Dio interceptor 401 refresh, FCM background handler, AndroidManifest.xml.
Tugas: petakan potongan kode berikut ke OWASP Mobile Top 10 (2024).
Untuk setiap temuan, berikan: kategori, alasan, dampak, bukti yang perlu diperiksa,
dan langkah verifikasi. Tandai ketidakpastian. Jangan mengarang API atau perilaku paket.
[Kode tersamarkan: api_client.dart, secure_token_store.dart, firebase_push_repository.dart, AndroidManifest.xml]
```

*(Tidak ada token, email pengguna, keystore, `google-services.json`, maupun URL privat yang dimasukkan ke prompt.)*

### AI Verification Checklist (Evaluasi Kritis)

| Pertanyaan Verifikasi | Hasil Evaluasi Manual |
| --- | --- |
| Apakah temuan merujuk kode yang benar-benar ada? | Ya, seluruh lokasi baris pada `AndroidManifest.xml`, `api_client.dart`, `firebase_push_repository.dart`, dan `MainActivity.kt` diverifikasi langsung terhadap source tree saat ini. |
| Apakah ada **false positive** yang ditolak? | **Ya — 2 rekomendasi ditolak:** (1) Saran menambahkan `AndroidOptions(encryptedSharedPreferences: true)` pada `SecureTokenStore` **ditolak** karena paket `flutter_secure_storage` versi `11.2.0` telah beralih dari `EncryptedSharedPreferences` yang usang ke mekanisme enkripsi native Keystore modern; (2) Saran mengganti `InMemoryTokenStore` di test ditolak karena memang sengaja dipakai sebagai fake pengujian sesuai Codelab #9. |
| Apakah ada **false negative** yang dilengkapi manual? | **Ya:** review awal belum menyoroti `MainActivity.kt` (`FLAG_SECURE` yang perlu dibatasi khusus release agar screenshot debug tidak terblokir) dan absennya `--obfuscate --split-debug-info` di `.github/workflows/ci.yml`. Keduanya ditambahkan sebagai `SEC-004` dan `SEC-005`. |
| Apakah perbaikan berpotensi menimbulkan risiko baru? | Diantisipasi: `FLAG_SECURE` dibatasi hanya untuk build non-debug agar tidak menghambat dokumentasi debug; `validateSecureBaseUrl` diuji agar tidak mematahkan 90 test lama; `configurePinnedHttpAdapter` bersifat opsional (`pinnedCaBytes`) agar tidak menyebabkan *lockout* sebelum sertifikat backend produksi siap. |
| Apakah tersedia test & bukti verifikasi? | Ya: 9 test keamanan baru di `test/security/security_hardening_test.dart` + seluruh 90 test lama lulus (**99/99 test lulus**), `dart format` 0 perubahan, `flutter analyze --fatal-infos` 0 temuan. |

### Refactoring Challenge yang Dikerjakan
- **Temuan prioritas tinggi yang dipilih:** `SEC-002` (hardening komunikasi API di `api_client.dart`) dan `SEC-003` (redaksi log release-safe di `lib/core/secure_logger.dart`).
- **Hasil verifikasi:**
  - `dart format --output=none --set-exit-if-changed lib test integration_test` → 52 file, 0 perubahan.
  - `flutter analyze --fatal-infos` → `No issues found!`.
  - `flutter test --coverage` → **99/99 test lulus**.
