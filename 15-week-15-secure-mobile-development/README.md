# Minggu 15 — Secure Mobile Development

Project yang diaudit dan diperkeras (*hardened*): [`campus_notify`](../11-week-11-performance-optimization/campus_notify) (versi `1.2.0+3`, melanjutkan baseline Minggu 11–14).

## Tujuan & Ruang Lingkup

Meninjau keamanan aplikasi **Campus Notify** secara sistematis berdasarkan **OWASP Mobile Top 10 (2024)**, menerapkan perbaikan *hardening* nyata pada kode serta konfigurasi Android/CI, menulis uji keamanan negatif, dan mendokumentasikan risiko sisa secara jujur dan dapat dipertanggungjawabkan.

## Dokumen Deliverable

- [`docs/threat-model.md`](docs/threat-model.md) — Pemetaan OWASP Mobile Top 10 (2024) dan tabel 6 aset, ancaman, kontrol awal, serta prioritas risiko.
- [`docs/security-review.md`](docs/security-review.md) — Inventaris, audit dependensi, 5 temuan nyata (`SEC-001`–`SEC-005`) dengan bukti sebelum/sesudah, serta dokumentasi **AI Prompt Challenge, Verification Checklist, dan Refactoring Challenge**.
- [`docs/risk-register.md`](docs/risk-register.md) — Risiko sisa (`RSK-01`–`RSK-05`), justifikasi keputusan menerima/menunda risiko, serta jawaban **Mini Project / Industry Challenge** (rencana verifikasi satu sprint & trade-off).
- [`screenshots/`](screenshots/) — Direktori bukti tangkapan layar tersamarkan (bila pengujian dinamis perangkat tambahan diambil).

## Ringkasan 5 Perbaikan Hardening Nyata

1. **`SEC-001` (Android Manifest & Network Security Config):** Menambahkan `android:allowBackup="false"`, `android:usesCleartextTraffic="false"`, `android:networkSecurityConfig="@xml/network_security_config"`, serta `android/app/src/main/res/xml/network_security_config.xml` (menolak HTTP cleartext dan hanya mempercayai CA sistem).
2. **`SEC-002` (API Security, Environment Config, & Certificate Pinning):** Memisahkan `defaultApiBaseUrl` lewat `String.fromEnvironment('API_BASE_URL', ...)`, menolak URL non-HTTPS melalui `validateSecureBaseUrl()`, serta menambahkan `configurePinnedHttpAdapter()` dengan `SecurityContext(withTrustedRoots: false)` dan `badCertificateCallback = (_, _, _) => false` di `api_client.dart`.
3. **`SEC-003` (Redaksi Log & Penonaktifan Log di Release):** Membuat `lib/core/secure_logger.dart` (`redactSensitiveLog` + `secureDebugLog` khusus `kDebugMode`) dan mengganti seluruh `debugPrint` mentah di `main.dart`, `firebase_push_repository.dart` (menghapus pencetakan `title` notifikasi), serta `firebase_telemetry_reporter.dart`.
4. **`SEC-004` (Proteksi Layar Release):** Menambahkan `WindowManager.LayoutParams.FLAG_SECURE` di `MainActivity.kt` khusus untuk build release (`(applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) == 0`).
5. **`SEC-005` (Obfuscation Build Release di CI):** Memperbarui job `build-week-11` pada [`.github/workflows/ci.yml`](../.github/workflows/ci.yml) agar membangun APK & AAB dengan `--obfuscate --split-debug-info=build/symbols`.

## Perintah Pemeriksaan & Hasil Verifikasi

Jalankan dari direktori `11-week-11-performance-optimization/campus_notify`:

```bash
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --fatal-infos
flutter test --coverage
flutter pub outdated
flutter pub deps --style=compact
```

### Hasil Terakhir

- `dart format --output=none --set-exit-if-changed lib test integration_test`: **lulus** (52 file, 0 perubahan).
- `flutter analyze --fatal-infos`: **lulus** (`No issues found!`).
- `flutter test --coverage`: **lulus (99/99 test)** — 90 test regresi + 9 test keamanan negatif baru di [`test/security/security_hardening_test.dart`](../11-week-11-performance-optimization/campus_notify/test/security/security_hardening_test.dart).
- `flutter pub outdated` & `flutter pub deps --style=compact`: **selesai** — `flutter_secure_storage 11.2.0` dan `dio 5.11.1` mutakhir; pembaruan major Firebase dicatat di `docs/risk-register.md` (`RSK-04`).

> **Catatan keterbatasan pengujian dinamis:** Demo `adb shell run-as` pada build debug dan pengujian *certificate pinning* terhadap server produksi belum dijalankan karena backend produksi belum tersedia; skenario negatif pinning, cleartext, dan 401/403 diverifikasi melalui unit test otomatis tanpa memalsukan bukti perangkat.

## Refleksi

### Risiko keamanan apa yang paling berdampak pada aplikasi Anda dan mengapa?

Kombinasi **Insecure Communication (`M5`)** dan **Security Misconfiguration (`M8`)** pada konfigurasi jaringan serta backup Android. Tanpa `allowBackup="false"`, `usesCleartextTraffic="false"`, dan validasi HTTPS, kredensial sesi (`Authorization: Bearer` dan token lokal) berisiko terekspos melalui backup perangkat atau penyadapan di jaringan publik sehingga penyerang dapat mengambil alih sesi mahasiswa.

### Kontrol mana yang gagal atau belum ada, dan bagaimana Anda memprioritaskan perbaikannya?

Sebelum review Minggu 15, ada lima celah utama: konfigurasi `AndroidManifest.xml` belum mengunci backup/cleartext, `api_client.dart` belum menolak `http://` atau menyediakan *certificate pinning*, `debugPrint` masih aktif di release (termasuk mencetak judul notifikasi FCM), `MainActivity.kt` belum memakai `FLAG_SECURE`, dan CI belum menerapkan `--obfuscate`. Prioritas diurutkan berdasarkan *likelihood × impact*: penguncian platform & transportasi API dikerjakan lebih dulu (`SEC-001`, `SEC-002`), disusul pencegahan kebocoran data/log (`SEC-003`, `SEC-004`) dan perlindungan binary (`SEC-005`).

### Bagian mana dari hasil AI yang Anda tolak setelah verifikasi, dan apa alasannya?

Dua saran ditolak setelah pemeriksaan manual: (1) menambahkan `AndroidOptions(encryptedSharedPreferences: true)` pada `SecureTokenStore`, karena `flutter_secure_storage` versi `11.2.0` yang terpasang sudah menggantikan `EncryptedSharedPreferences` dengan enkripsi Keystore modern sehingga opsi lama tidak lagi relevan; dan (2) saran mengubah `InMemoryTokenStore` di lapisan test, karena kelas tersebut memang sengaja dirancang sebagai fake deterministik untuk pengujian tanpa Keystore nyata.

### Risiko sisa apa yang Anda terima, dan dengan justifikasi apa?

Tiga risiko sisa utama diterima secara sadar untuk tahap praktikum/beta: (1) *certificate pinning* belum diikat ke CA produksi (`RSK-01`) karena belum ada backend produksi dan *backup pin* — mengaktifkannya sekarang justru berisiko memutus koneksi saat rotasi sertifikat; (2) kartu debug masih ditampilkan (`RSK-03`) dengan token ter-mask 12 karakter dan uji crash terkunci flag demi verifikasi praktikum, sebelum disembunyikan pada rilis publik; serta (3) penundaan upgrade major Firebase SDK (`RSK-04`) demi menjaga stabilitas build selama penutupan celah berprioritas tinggi.
