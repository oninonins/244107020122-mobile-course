# Laporan Rilis Beta — Minggu 14 (Deployment dan Monitoring)

## 1. Identitas Kandidat Rilis

| Atribut | Nilai |
| --- | --- |
| Aplikasi | `campus_notify` ([`11-week-11-performance-optimization/campus_notify`](../../11-week-11-performance-optimization/campus_notify)) |
| Versi aplikasi (`pubspec.yaml`) | `1.2.0+3` (`versionName: 1.2.0`, `versionCode: 3`; naik dari `1.1.0+2`) |
| Branch / commit kandidat | `develop` (`1d7284b`, di atas `1d06d4f`) |
| Tag rilis yang disarankan | `v1.2.0-beta.1` (dibuat setelah pipeline CI & verifikasi perangkat lulus) |
| Jalur distribusi uji internal | **Firebase App Distribution** (privat; akun Google Play Console tidak tersedia) |
| Perangkat uji yang disiapkan | `24094RAD4G` (`android-arm64`, Android 16 / API 36) |

### Ringkasan perubahan pada kandidat `1.2.0+3`

1. Menambahkan dependensi `firebase_crashlytics` (`^5.4.1`) dan `firebase_analytics` (`^12.6.1`) serta plugin Gradle `com.google.firebase.crashlytics` (`3.0.6`).
2. Menambahkan dukungan release signing berbasis `android/key.properties` di `android/app/build.gradle.kts` dengan validasi fail-fast (`requireNotNull`) dan fallback aman ke `debug` signing agar runner CI tanpa secret keystore tetap hijau.
3. Menambahkan lapisan monitoring (`lib/features/monitoring/`) mengikuti Clean Architecture + Riverpod:
   - Kontrak `TelemetryReporter`, validator nama event `isValidAnalyticsEventName`, dan penyaring parameter sensitif `sanitizeTelemetryParameters` di lapisan `domain/`.
   - Implementasi `FirebaseTelemetryReporter` dan `configureCrashlyticsErrorHandlers()` (`FlutterError.onError` + `PlatformDispatcher.instance.onError`) di lapisan `data/`, dipanggil dari `main()` tepat setelah `Firebase.initializeApp()`.
   - Provider `telemetryReporterProvider` di lapisan `presentation/` tanpa impor langsung SDK Firebase di widget.
4. Menambahkan kartu `Debug Telemetry (Beta)` terisolasi (`RepaintBoundary`) di `HomePage` untuk menguji event `beta_feedback_sent`, laporan non-fatal error, dan uji crash fatal berkonfirmasi (khusus perangkat uji), serta pencatatan event non-sensitif `announcement_menu_opened`.
5. Menambahkan 9 unit & widget test baru (`test/monitoring/telemetry_reporter_test.dart` dan `test/presentation/telemetry_debug_card_test.dart`).
6. Membatasi kartu `Debug Telemetry (Beta)` dan tombol uji crash dengan flag build `TELEMETRY_DEBUG` (`lib/features/monitoring/telemetry_debug.dart`). Build rilis biasa tidak lagi membawa tombol yang bisa memicu crash fatal buatan.

---

## 2. Hasil Pemeriksaan Pra-Rilis & Artefak Build

Seluruh pemeriksaan dijalankan dari direktori `11-week-11-performance-optimization/campus_notify`:

| Pemeriksaan | Perintah | Status | Ringkasan Hasil |
| --- | --- | --- | --- |
| Format kode | `dart format --output=none --set-exit-if-changed lib test integration_test` | Lulus | 50 file diperiksa, 0 perlu diubah. |
| Analisis statis | `flutter analyze --fatal-infos` | Lulus | `No issues found!` (0 error, 0 warning, 0 info). |
| Pengujian otomatis | `flutter test --coverage` | Lulus | **90/90 test lulus** (81 test lama + 9 test telemetry & isolasi rebuild `_SessionCards`). |
| Build AAB release | `flutter build appbundle --release --dart-define=TELEMETRY_DEBUG=true` | Lulus | `build/app/outputs/bundle/release/app-release.aab` (`54.065.843` byte / `51.6 MB`), SHA-256: `8743119B280E16262C6766CE9E45235BBAC5A3F222B32C0814CE8FF3FEE14D70`. |
| Build APK release (universal) | `flutter build apk --release --dart-define=TELEMETRY_DEBUG=true` | Lulus | `build/app/outputs/flutter-apk/app-release.apk` (`54.244.025` byte / `51.7 MB`), SHA-256: `BC66FF6320FD71B87D844362596B57BEA4E62D4E911EACEDE478CAFECB54D3D8`. |
| Pipeline GitHub Actions (`ci.yml`) | `verify-week-11` + `build-week-11` | Lulus | [Run `46647708670`](https://github.com/oninonins/244107020122-mobile-course/actions/runs/46647708670) pada commit `1d7284b`; artefak `android-builds` (`79.273.885` byte) tersedia sampai 8 Desember 2026. |

> **Artefak CI bukan kandidat distribusi.** Runner tidak memiliki `android/key.properties`, sehingga `build-week-11` memakai fallback debug signing. APK/AAB yang ditandatangani upload keystore adalah hasil build lokal di tabel atas. Jangan mengunggah artefak CI ke Firebase App Distribution atau Play Console.

> **Catatan peringatan build (non-blocking):** Gradle mencatat peringatan bahwa plugin `firebase_analytics`, `firebase_core`, dan `firebase_crashlytics` masih menerapkan Kotlin Gradle Plugin (KGP) alih-alih Built-in Kotlin. Build AAB tetap sukses dan ditandatangani dengan benar.

---

## 3. Konfigurasi Signing, Keamanan, dan Privasi Telemetry

- **Upload keystore lokal:** Dibuat secara lokal pada `android/app/upload-keystore.jks` (RSA 2048-bit, alias `upload`) dan dirujuk oleh `android/key.properties`. Password dibuat acak secara lokal dan tidak pernah dicetak ke log maupun disimpan di repository.
- **Perlindungan rahasia di Git:** Diverifikasi lewat `git status -sb` bahwa `android/app/upload-keystore.jks`, `android/key.properties`, dan `android/app/google-services.json` seluruhnya terabaikan oleh `android/.gitignore`.
- **Fallback CI:** Pada GitHub Actions (`build-week-11`), karena `android/key.properties` tidak tersedia, `build.gradle.kts` otomatis menggunakan `debug` signing sehingga verifikasi build CI tetap hijau tanpa menyimpan keystore produksi di workflow PR/CI dasar.
- **Gerbang kartu debug:** `lib/features/monitoring/telemetry_debug.dart` menetapkan `telemetryDebugEnabled = bool.fromEnvironment('TELEMETRY_DEBUG') || kDebugMode`. Kartu `Debug Telemetry (Beta)` hanya dibangun bila flag aktif, dan `triggerTestCrash()` menolak berjalan tanpa flag. Build beta untuk verifikasi memakai `--dart-define=TELEMETRY_DEBUG=true`; build rilis biasa tidak membawa tombol crash.
- **Sanitasi data telemetry:** `sanitizeTelemetryParameters()` secara otomatis membuang key sensitif (`email`, `token`, `password`, `authorization`, `uid`, `user_id`, `session`, dll.) serta nilai string yang menyerupai alamat email atau token `Bearer`/`JWT` (`eyJ...`) sebelum dikirim ke Firebase Analytics.

### Skema Event Analytics Non-Sensitif

| Nama Event | Pemicu | Parameter | Data Sensitif |
| --- | --- | --- | --- |
| `beta_feedback_sent` | Tombol **Kirim event Analytics** pada kartu `Debug Telemetry (Beta)` di `HomePage` | `screen_name: 'home'` | Tidak ada |
| `announcement_menu_opened` | Mengetuk kartu menu **Pengumuman Campus** atau **Daftar Pengumuman** di `HomePage` | `screen_name: 'home'`, `target: 'announcement_detail' \| 'announcement_list'` | Tidak ada |

---

## 4. Bukti Distribusi & Pengujian Perangkat

### Keterbatasan Layanan Distribusi

Akun **Google Play Console** (track *Internal testing*) tidak tersedia pada pengerjaan praktikum ini. Sebagai jalur alternatif privat sesuai Codelab #1 dan #3, distribusi beta diarahkan menggunakan **Firebase App Distribution** pada project Firebase yang sama dengan `android/app/google-services.json`.

### Status Distribusi & Pengujian Perangkat

| Item Verifikasi | Status | Detail / Bukti |
| --- | --- | --- |
| Unggah APK beta (`1.2.0+3`) ke Firebase App Distribution | **Belum dilakukan** | APK siap: `build/app/outputs/flutter-apk/app-release.apk`, SHA-256 `BC66FF63...`, build `--dart-define=TELEMETRY_DEBUG=true`. Login Firebase CLI/Console belum selesai pada sesi ini (butuh authorization code akun Google), jadi unggahan dan undangan tester ditunda. |
| Instalasi & uji alur utama di `24094RAD4G` (Android 16 / API 36) | **Selesai terbatas** | APK rilis terpasang dan berjalan; sesi login mock aktif, kartu Debug Telemetry tampil. Alur login → dashboard → daftar pengumuman → pencarian → logout tidak diulang seluruhnya pada sesi ini. Screenshot: [`screenshots/01-debug-telemetry.jpeg`](../screenshots/01-debug-telemetry.jpeg). |
| Verifikasi event `beta_feedback_sent` | **Terverifikasi di UI, belum di dashboard** | Tombol **Kirim event Analytics** ditekan; status sukses tampil di kartu. Dashboard Analytics/DebugView belum dibuka, dan baris `FA` untuk aplikasi ini tidak tertangkap di logcat, sehingga pengiriman ke server belum dapat diklaim. Screenshot: [`screenshots/02-analytics-nonfatal-status.jpeg`](../screenshots/02-analytics-nonfatal-status.jpeg). |
| Verifikasi non-fatal error & crash fatal uji di Crashlytics | **Terverifikasi di perangkat, belum di dashboard** | Non-fatal: status "Error non-fatal terkirim ke Crashlytics" tampil di UI. Fatal: aplikasi tertutup, logcat mencatat `FATAL EXCEPTION` dengan `FirebaseCrashlyticsTestCrash`, dan `exit-info` mencatat `reason=4 (APP CRASH(EXCEPTION))` pada `2026-12-05 22:01:12`. Munculnya isu di dashboard Crashlytics belum dicek. Screenshot: [`screenshots/03-crash-fatal.jpeg`](../screenshots/03-crash-fatal.jpeg). |

Bukti tambahan ada di [`README.md`](../README.md#bukti-verifikasi-perangkat). Distribusi ke tester dan verifikasi dashboard **belum** diklaim selesai.

---

## 5. Temuan, Triage, dan Keputusan Rilis

### Temuan selama Penyiapan Kandidat Rilis

| ID | Sumber | Deskripsi Masalah | Dampak | Akar Masalah & Perbaikan | Status |
| --- | --- | --- | --- | --- | --- |
| `REL-01` | `flutter analyze --fatal-infos` | `unnecessary_import` pada `dart:ui` di `firebase_telemetry_reporter.dart`. | Memblokir gerbang CI (`--fatal-infos`). | `PlatformDispatcher` sudah diekspor oleh `package:flutter/foundation.dart`. Impor `dart:ui` dihapus; `flutter analyze --fatal-infos` kembali 0 issue. | Selesai |
| `REL-02` | `flutter build appbundle --release` | Task `:app:signReleaseBundle` gagal dengan `java.lang.NullPointerException` di `FinalizeBundleTask$BundleToolRunnable`. | Memblokir pembuatan AAB bertanda tangan rilis. | `Set-Content -Encoding UTF8` di Windows PowerShell 5.1 menyisipkan UTF-8 BOM (`EF BB BF`) pada `android/key.properties`, sehingga kunci pertama dibaca sebagai `\uFEFFstorePassword` dan `storePassword` bernilai `null`. Diperbaiki dengan menulis ulang `key.properties` sebagai UTF-8 tanpa BOM (`73 74 6F`) serta menambahkan `requireNotNull(...)` pada `android/app/build.gradle.kts`. Build AAB ulang lulus (`51.6 MB`). | Selesai |
| `REL-03` | Build lokal Android | Build AAB/APK lokal memerlukan waktu lama (~3,5–8 menit). | Memperlambat iterasi lokal (tidak memengaruhi stabilitas runtime). | `kotlin.incremental=false` (project di `D:`, pub cache di `C:`) dan kompilasi 3 ABI sekaligus. Untuk uji perangkat lokal `24094RAD4G`, gunakan `--target-platform android-arm64`. | Dimiti­gasi |
| `REL-04` | Tinjauan kode rilis | Kartu `Debug Telemetry (Beta)` dan tombol `Uji crash fatal` ikut ter-build pada semua build rilis tanpa pembatas. | Tester atau pengguna rilis bisa memicu crash fatal buatan; UI debug tampil di build produksi. | Ditambahkan `lib/features/monitoring/telemetry_debug.dart` dengan flag `TELEMETRY_DEBUG` (default mati pada rilis, aktif otomatis pada debug). Kartu disembunyikan dan `triggerTestCrash()` menolak berjalan tanpa flag. Artefak `1.2.0+3` dibangun ulang dengan flag aktif untuk keperluan uji beta. | Selesai |

### Keputusan Rilis Saat Ini

- **Keputusan:** **TAHAN PERLUASAN DISTRIBUSI (Siap Uji Internal Terbatas, Belum Siap Perluasan Beta)**
- **Alasan:** Gerbang kualitas kode (format, analyzer `--fatal-infos`, 90/90 test), build release bertanda tangan, dan tiga skenario telemetry pada perangkat `24094RAD4G` sudah terverifikasi lokal. Namun distribusi via Firebase App Distribution belum diunggah dan dashboard Crashlytics/Analytics belum dikonfirmasi, sehingga bukti untuk perluasan beta belum lengkap.
- **Penanggung jawab:** Pengembang `campus_notify` (NIM `244107020122`).
- **Langkah berikutnya sebelum memperluas distribusi:**
  1. Workflow terbaru untuk `782338a` sudah hijau (run `47531230823`). Artefak CI hanya untuk verifikasi build, bukan distribusi.
  2. Selesaikan login Firebase CLI (`firebase login`), lalu unggah `build/app/outputs/flutter-apk/app-release.apk` (`51.7 MB`, SHA-256 `BC66FF63...`) ke **Firebase App Distribution** dan undang tester.
  3. Buka dashboard Analytics dan Crashlytics untuk memastikan event/isu dari build `1.2.0 (3)` benar-benar muncul, lalu lampirkan screenshot-nya.

---

## 6. Catatan Penggunaan AI dan Sanitasi Log

### Aturan Sanitasi Sebelum Analisis AI

Sebelum log atau error dibagikan ke asisten AI untuk membantu diagnosis, data berikut dipastikan **tidak disertakan atau disamarkan**:
- Password keystore (`storePassword`, `keyPassword`) — dibuat otomatis tanpa dicetak ke log dan tidak dimasukkan ke prompt.
- Isi `android/app/google-services.json`, token FCM penuh, access/refresh token, dan email pengguna produksi.
- Identitas perangkat sensitif yang tidak diperlukan pada screenshot laporan.

### Contoh Konteks Log Tersamarkan & Verifikasi Saran AI

1. **Kasus `REL-02` (`:app:signReleaseBundle` `NullPointerException`):**
   - **Potongan log tersamarkan yang dianalisis:**
     ```text
     Execution failed for task ':app:signReleaseBundle'.
     > A failure occurred while executing com.android.build.gradle.internal.tasks.FinalizeBundleTask$BundleToolRunnable
        > java.lang.NullPointerException (no error message)
     ```
   - **Hipotesis AI:** `java.util.Properties.load()` gagal membaca `storePassword` pada baris pertama `android/key.properties` akibat UTF-8 BOM (`EF BB BF`) yang disisipkan PowerShell 5.1.
   - **Verifikasi faktual:**
     - Inspeksi 3 byte pertama `android/key.properties` (tanpa membaca isi password) membuktikan header `EF BB BF`.
     - Setelah BOM dihapus (3 byte pertama menjadi `73 74 6F` = `sto`) dan validasi `requireNotNull` ditambahkan ke `build.gradle.kts`, `flutter build appbundle --release` dijalankan ulang dan berhasil membangun `app-release.aab` (`51.6 MB`).
2. **Verifikasi implementasi telemetry dengan kode & test:**
   - Seluruh kode monitoring yang disusun dibuktikan secara objektif dengan `dart format --output=none --set-exit-if-changed`, `flutter analyze --fatal-infos` (0 issue), dan `flutter test --coverage` (90/90 lulus, termasuk test sterilitas parameter sensitif dan test isolasi rebuild `_SessionCards`).
