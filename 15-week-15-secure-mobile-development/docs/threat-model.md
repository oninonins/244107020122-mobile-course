# Threat Model — Campus Notify (Minggu 15)

## 1. Ruang Lingkup & Prinsip Dasar

- **Aplikasi yang ditinjau:** [`campus_notify`](../../11-week-11-performance-optimization/campus_notify) (versi `1.2.0+3`, Flutter `3.47.5`, Android arm64/universal).
- **Prinsip dasar:** *Jangan mempercayai klien (never trust the client).* Perangkat dapat hilang, di-root, atau berada pada jaringan publik; keputusan otorisasi final wajib di server, sementara klien bertanggung jawab atas penyimpanan aman, transportasi TLS, minimisasi data, redaksi log, dan hardening build.

## 2. Pemetaan OWASP Mobile Top 10 (2024) pada Campus Notify

| Kode | Kategori OWASP (2024) | Relevansi pada `campus_notify` | Status Kontrol Saat Ini |
| --- | --- | --- | --- |
| **M1** | Improper Credential Usage | Access/refresh token, token FCM, dan `API_BASE_URL` di `api_client.dart`. | Token disimpan di `flutter_secure_storage`; konfigurasi `API_BASE_URL` dipisah via `String.fromEnvironment`; log disamarkan oleh `secure_logger.dart`. |
| **M2** | Inadequate Supply Chain Security | 11 direct dependencies (`dio`, `firebase_*`, `flutter_secure_storage`, `go_router`, dll.). | Versi dikunci di `pubspec.lock`; audit `flutter pub outdated` & `flutter pub deps` dilakukan (detail di `security-review.md`). |
| **M3** | Insecure Authentication / Authorization | Login, route guard (`GoRouter`), refresh token pada HTTP 401, dan akses pengumuman. | Guard route + penghapusan token otomatis saat 401/refresh gagal; otorisasi server & IDOR menjadi tanggung jawab backend produksi (tercatat di `risk-register.md`). |
| **M4** | Insufficient Input / Output Validation | Validasi email/password (`Login.validate`), parsing JSON `AnnouncementModel.fromJson`, dan deep link `routeFromMessage`. | Validasi klien & parsing defensif aktif; validasi otoritatif tetap wajib di backend. |
| **M5** | Insecure Communication | Panggilan `POST /devices` via `Dio` dan komunikasi Firebase. | `usesCleartextTraffic="false"`, `network_security_config.xml` (CA sistem saja), penolakan `http://` di `api_client.dart`, dan dukungan `configurePinnedHttpAdapter`. |
| **M6** | Inadequate Privacy Controls | Email mahasiswa, konten notifikasi FCM, log diagnostik, Analytics/Crashlytics, tangkapan layar. | `sanitizeTelemetryParameters` membuang PII; `secureDebugLog` nonaktif di release & menyamarkan email/token; `FLAG_SECURE` aktif di build release. |
| **M7** | Insufficient Binary Protections | Reverse engineering APK/AAB release. | Build CI menggunakan `--obfuscate --split-debug-info=build/symbols` dan R8 Android. |
| **M8** | Security Misconfiguration | `AndroidManifest.xml` (`allowBackup`, cleartext, komponen `exported`, permission). | `android:allowBackup="false"`, `android:usesCleartextTraffic="false"`, permission minimal (`POST_NOTIFICATIONS`, `VIBRATE`), hanya `MainActivity` yang `exported="true"`. |
| **M9** | Insecure Data Storage | Penyimpanan token sesi di perangkat Android. | Menggunakan `flutter_secure_storage` (`SecureTokenStore`), bukan `SharedPreferences` atau file JSON biasa. |
| **M10** | Insufficient Cryptography | Enkripsi penyimpanan lokal & TLS. | Tidak ada kriptografi buatan sendiri; mengandalkan Android Keystore (`flutter_secure_storage`) dan TLS standar sistem/Dart `SecurityContext`. |

## 3. Inventaris Aset, Ancaman, Kontrol, dan Risiko Awal

| ID Aset | Aset yang Dilindungi | Klasifikasi Data | Potensi Pelaku & Jalur Serangan | Kontrol yang Sudah Ada (Sebelum Hardening W15) | Risiko Awal (Likelihood × Impact) |
| --- | --- | --- | --- | --- | --- |
| **AST-01** | **Access Token & Refresh Token** | Terbatas | Penyerang dengan akses fisik/root mengambil data dari backup Android (`allowBackup`) atau log error; pencurian sesi lewat intercept jaringan. | `SecureTokenStore` (`flutter_secure_storage`), masking 12 karakter di UI debug (`maskToken`), hapus lokal saat logout/401. | **Tinggi** (Sedang × Tinggi) — backup & cleartext belum dikunci di manifest. |
| **AST-02** | **Identitas & Sesi Pengguna (Email Mahasiswa)** | Konfidensial | Kebocoran email/sesi lewat log debug (`debugPrint`), screenshot/Recents Android, atau parameter Analytics/Crashlytics. | `sanitizeTelemetryParameters` di `telemetry_reporter.dart` membuang key `email`/`token`. | **Sedang** (Sedang × Sedang) — `debugPrint` aktif di release & belum ada `FLAG_SECURE`. |
| **AST-03** | **Token FCM & Payload Notifikasi** | Konfidensial | Kebocoran judul/isi pengumuman privat melalui `debugPrint` di `firebaseMessagingBackgroundHandler` atau penyalahgunaan topik broadcast untuk data personal. | Topik dibatasi hanya untuk broadcast pengumuman; token FCM di-mask di UI. | **Sedang** (Sedang × Sedang) — handler background masih mencetak `title` ke logcat. |
| **AST-04** | **Komunikasi API (`POST /devices` & refresh)** | Konfidensial | Serangan *man-in-the-middle* (MITM) di Wi-Fi publik menggunakan HTTP cleartext atau CA palsu/user-installed. | `api_errors.dart` menangani `badCertificate` tanpa membocorkan detail internal; default URL memakai `https://`. | **Tinggi** (Sedang × Tinggi) — belum ada `network_security_config.xml`, belum menolak `http://`, dan belum ada adapter pinning. |
| **AST-05** | **Upload Keystore & `google-services.json`** | Terbatas | Kebocoran kunci penandatanganan rilis atau konfigurasi Firebase melalui commit Git atau log CI. | `key.properties`, `*.jks`, dan `google-services.json` ada di `android/.gitignore`; CI memakai secret `GOOGLE_SERVICES_JSON` dan tidak berjalan di PR fork. | **Rendah** (Rendah × Tinggi) — higiene Git sudah baik, perlu dijaga terus. |
| **AST-06** | **Binary Rilis (`APK`/`AAB`) & Rantai Pasok Dependensi** | Internal | Reverse engineering simbol Dart dari binary release tanpa obfuscation; kerentanan dari paket dependensi usang. | `pubspec.lock` mengunci versi; CI menjalankan `flutter analyze --fatal-infos` dan unit test. | **Sedang** (Sedang × Sedang) — CI belum memakai `--obfuscate` dan belum ada audit `flutter pub outdated`. |

## 4. Prioritas Penanganan

1. **Prioritas 1 (Tinggi):** Mengunci konfigurasi platform (`AndroidManifest.xml`, `network_security_config.xml`) dan komunikasi API (penolakan `http://`, pemisahan `API_BASE_URL`, dukungan *certificate pinning*).
2. **Prioritas 2 (Sedang):** Menonaktifkan & menyamarkan log di build release (`secure_logger.dart`), mengaktifkan `FLAG_SECURE` pada release (`MainActivity.kt`), dan menambahkan `--obfuscate --split-debug-info` di CI.
3. **Prioritas 3 (Pemantauan Berkelanjutan):** Audit dependensi berkala serta sinkronisasi otorisasi & *certificate pinning* saat backend produksi tersedia.
