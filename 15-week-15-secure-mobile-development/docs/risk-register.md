# Risk Register & Keputusan Risiko Sisa — Campus Notify (Minggu 15)

## 1. Daftar Risiko Sisa (Residual Risks)

| ID Risiko | Kategori OWASP | Deskripsi Risiko Sisa | Tingkat Risiko Sisa | Keputusan | Justifikasi Eksplisit | Pemilik & Jadwal Tinjau |
| --- | --- | --- | --- | --- | --- | --- |
| **RSK-01** | M5 | *Certificate pinning* belum diaktifkan secara default dengan berkas CA produksi (`assets/certs/api_ca.pem`) karena endpoint `/devices` masih berupa contoh (`example-campus-api.test`) dan belum ada backend produksi. | Sedang | **Ditunda (hingga backend produksi tersedia)** | Mengaktifkan pin tanpa sertifikat backend nyata & *backup pin* akan memblokir koneksi saat backend berganti sertifikat. Infrastruktur `configurePinnedHttpAdapter()` sudah disiapkan dan diuji secara negatif. | Pengembang / Sebelum rilis produksi |
| **RSK-02** | M3 | Autentikasi saat ini memakai `MockAuthRepository` lokal; pencabutan refresh token (*server-side revocation*), *rate limiting*, dan pengecekan otorisasi objek (anti-IDOR) belum dapat diverifikasi pada server produksi. | Sedang | **Diterima sementara (lingkungan praktikum)** | Klien sudah menghapus token lokal saat logout/401 dan menangani 401/403 secara aman (`api_errors.dart`, `api_client.dart`). Kontrol otorisasi server wajib aktif begitu backend sungguhan terhubung. | Tim Backend & Mobile / Sprint integrasi backend |
| **RSK-03** | M6, M8 | Kartu `Debug token` (ter-mask 12 karakter), `Debug FCM`, dan `Debug Telemetry (Beta)` masih tampil di `HomePage` untuk keperluan verifikasi praktikum. | Rendah | **Diterima sementara (build beta/praktikum)** | Token mentah tidak pernah ditampilkan (`maskToken` memotong 12 karakter, dikunci oleh `test/widget_test.dart`), dan uji crash fatal sudah dijaga oleh flag `telemetryDebugEnabled` + dialog konfirmasi. Kartu debug wajib disembunyikan (`kDebugMode`) sebelum publikasi Play Store. | Pengembang / Sebelum rilis produksi |
| **RSK-04** | M2 | Paket `firebase_core` (`4.15.2`), `firebase_crashlytics` (`5.4.1`), dan `firebase_analytics` (`12.6.1`) memiliki versi major lebih baru (`5.x`/`6.x`/`13.x`) dan masih memunculkan peringatan Kotlin Gradle Plugin (KGP). | Rendah | **Diterima sementara (dipantau)** | Build release dan 99/99 test berjalan stabil; upgrade major di luar lingkup hardening mendesak berisiko menimbulkan regresi konfigurasi Gradle AGP 9.1. Dijadwalkan pada jendela upgrade khusus. | Pengembang / Sprint pemeliharaan berikutnya |
| **RSK-05** | M8 | Build CI pada GitHub Actions (`build-week-11`) jatuh kembali ke `debug` signing karena secret keystore produksi belum disimpan di GitHub Secrets. | Rendah | **Diterima untuk artefak CI internal** | Artefak CI hanya untuk pengujian internal (terdokumentasi di Minggu 13), sedangkan build distribusi lokal memakai upload keystore (`android/key.properties`, di-gitignore). Untuk rilis Play Store, keystore harus dikelola lewat secret CI khusus rilis yang dibatasi environment-nya. | Pengembang / Sebelum publikasi Play Store |

---

## 2. Mini Project / Industry Challenge — Skenario Aplikasi Kampus (`Campus Notify`)

### a. Tiga Aset Paling Kritis & Ancamannya
1. **Access & Refresh Token (`AST-01`)** — ancaman: pencurian sesi melalui backup tidak terlindungi, log error, atau MITM di jaringan Wi-Fi kampus.
2. **Data Identitas & Notifikasi Mahasiswa (`AST-02`, `AST-03`)** — ancaman: kebocoran email/isi pesan melalui logcat release, tangkapan layar/Recents, atau payload Analytics/Crashlytics.
3. **Kunci Penandatanganan Rilis & Konfigurasi Firebase (`AST-05`)** — ancaman: kebocoran keystore/secret ke repositori Git atau pipeline PR yang memungkinkan pemalsuan APK.

### b. Dua Kontrol Wajib & Dua Risiko yang Secara Sadar Diterima
- **Dua kontrol wajib diterapkan:**
  1. **Perlindungan transportasi & platform (`SEC-001` & `SEC-002`)**: `allowBackup="false"`, `usesCleartextTraffic="false"`, `network_security_config.xml`, penolakan `http://`, dan penyimpanan token di `flutter_secure_storage`.
  2. **Minimisasi & redaksi kebocoran data (`SEC-003` & `SEC-004`)**: `secureDebugLog` (nonaktif di release + redaksi email/JWT/token), sanitasi parameter telemetry, serta `FLAG_SECURE` pada build release.
- **Dua risiko yang secara sadar diterima (sementara):**
  1. **Penundaan aktivasi *certificate pinning* live (`RSK-01`)** hingga sertifikat backend produksi dan *backup pin* tersedia (menghindari *outage* total saat rotasi sertifikat).
  2. **Penundaan upgrade major Firebase SDK (`RSK-04`)** agar fokus rilis tetap pada kontrol keamanan berdampak tinggi tanpa memicu regresi Gradle menjelang batas waktu.

### c. Rencana Verifikasi Satu Sprint (2 Minggu)
- **Hari 1–3:** Audit statis (`flutter analyze --fatal-infos`, secret scan, `flutter pub outdated`), finalisasi threat model dan daftar prioritas temuan.
- **Hari 4–7:** Implementasi hardening (`AndroidManifest`, `network_security_config`, `api_client`, `secure_logger`, `MainActivity`, CI `--obfuscate`) dan penulisan uji keamanan negatif.
- **Hari 8–10:** Uji regresi otomatis (`flutter test --coverage`) + verifikasi dinamis pada perangkat uji (uji `adb shell run-as` pada debug build untuk memastikan tidak ada token plaintext di `shared_prefs`, serta uji `FLAG_SECURE` dan obfuscated APK pada release build).
- **Hari 11–14:** Tinjau ulang *risk register*, persetujuan risiko sisa, dan dokumentasi rilis.

### d. Trade-off Keamanan, Kegunaan, dan Jadwal
- **Keamanan vs Kegunaan:** `FLAG_SECURE` mencegah kebocoran informasi dari tangkapan layar/Recents, tetapi menyulitkan pengguna atau penguji mengambil screenshot laporan bug. Kompromi yang dipilih: aktifkan otomatis hanya pada build release, sementara build debug tetap terbuka untuk dokumentasi uji.
- **Keamanan vs Ketersediaan (Operasional):** *Certificate pinning* memperkuat pertahanan terhadap MITM, namun tanpa proses rotasi dan *backup pin* dapat memutus akses seluruh pengguna saat sertifikat kedaluwarsa. Oleh karena itu infrastrukturnya disiapkan terlebih dahulu dan baru diaktifkan penuh bersama tim backend.
- **Keamanan vs Jadwal:** Mengunci versi dependensi yang sudah stabil (`pubspec.lock`) sambil menyelesaikan 5 temuan berprioritas tinggi lebih efektif mengurangi risiko nyata dibanding menghabiskan jadwal untuk migrasi major SDK yang belum mendesak.
