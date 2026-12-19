# Portfolio Summary — Pemrograman Mobile (Semester 5)

- **Nama:** Farrelino Athaillah Ribera
- **NIM:** `244107020122`
- **Program Studi:** D4 Teknik Informatika — Jurusan Teknologi Informasi, Politeknik Negeri Malang
- **Repository:** [oninonins/244107020122-mobile-course](https://github.com/oninonins/244107020122-mobile-course)
- **Cakupan:** Minggu 1 sampai Minggu 15.

---

## 1. Ringkasan Eksekutif

Repository ini mendokumentasikan proses rekayasa aplikasi mobile berbasis Flutter dari dasar hingga standar kesiapan rilis:

1. **Fondasi Mobile & Offline-First (Minggu 1–5):** membangun 5 proyek eksplorasi terpisah yang mencakup UI deklaratif responsif (`LayoutBuilder`, aksesibilitas `Semantics`), navigasi `GoRouter` + state management `Riverpod 3`, konsumsi REST API dengan `Dio` (pagination & error mapping), serta penyimpanan lokal `sqflite` + `SharedPreferences` dengan pola *cache-first* dan sinkronisasi flag *dirty*.
2. **Proyek Inti Berkelanjutan — Campus Notify (Minggu 6–15):** membangun dan mengembangkan satu aplikasi notifikasi pengumuman kampus secara iteratif melewati autentikasi aman, refactor Clean Architecture, review kode & Git Flow, pengembangan dibantu AI, integrasi fitur OCR berbasis model vision, optimasi performa terukur, pengujian menyeluruh, otomasi CI/CD, rilis beta + monitoring Crashlytics/Analytics, hingga audit & hardening keamanan berbasis OWASP Mobile Top 10 (2024).

---

## 2. Evolusi Proyek Utama: Campus Notify

### Tahapan Pengembangan & Bukti Terukur

| Fase | Minggu | Fokus & Perubahan Utama | Bukti & Metrik Kunci |
| --- | :---: | --- | --- |
| **Core Auth & Push** | 6 | Login + route guard `GoRouter`, penyimpanan token di `flutter_secure_storage`, Dio interceptor refresh token (HTTP 401), FCM (permission, `onTokenRefresh`, topic `pengumuman-kampus`, deep link 3 state: foreground/background/terminated). | Matriks uji 3 state FCM + screenshot di [`06-week-6-...`](06-week-6-authentication-security-fcm/README.md). |
| **Clean Architecture** | 7 | Refactor *feature-first* (`presentation -> domain <- data`) untuk `auth`, `announcements`, `notifications`; pisahkan entity vs model, kontrak repository di `domain/`, use case murni, dan sterilitas UI dari `Dio`/`Firebase`/`FlutterSecureStorage`. | 3 grep sterilitas = **0 pelanggaran** ([`verification-grep.md`](07-week-7-clean-architecture/docs/verification-grep.md)); **43 test lulus**. |
| **Review & Disiplin Git** | 8 | Git Flow (`main`, `develop`, `feature/*`, `fix/*`), 4 Pull Request (<300 baris) + issue tracking, perbaikan bug *stale session debug* lewat 2 putaran review (PR #2), CI otomatis pada PR. | 4 PR merged; **48 test lulus**; dokumentasi [`review-checklist.md`](08-week-8-mid-project-review/docs/review-checklist.md) & [`ai-review-vs-keputusan.md`](08-week-8-mid-project-review/docs/ai-review-vs-keputusan.md). |
| **AI-Assisted Dev** | 9 | Penambahan fitur **Pencarian Pengumuman** (`/daftar-pengumuman`, filter judul + isi, case-insensitive, 2 empty state) memakai siklus *prompt → generate → verify → test → refactor → explain*, plus perbaikan bug `AnnouncementModel.fromJson`. | Filter murni di domain; **71 test lulus**; catatan prompt & koreksi di [`09-week-9-.../docs/ai-log.md`](09-week-9-ai-assisted-development/docs/ai-log.md). |
| **Integrasi Fitur AI** | 10 | Cabang fitur **Pindai Pengumuman (OCR)** (`/pindai`) di [`10-week-10-.../campus_notify`](10-week-10-ai-feature-integration/campus_notify) memakai model vision OpenRouter (`google/gemma-4-31b-it:free` + 2 fallback), kompresi gambar <=1280 px, kontrak `Uint8List` bebas Flutter, penyimpanan API key aman, dan batasan privasi (hanya dokumen publik). | Arsitektur tetap steril; **80 test lulus**; catatan di [`10-week-10-.../docs/ai-log.md`](10-week-10-ai-feature-integration/docs/ai-log.md). |
| **Optimasi Performa** | 11 | Profiling pada mode `--profile`: cache daftar + filter di memori, debounce pencarian 300 ms, isolasi state `_FcmDebugCard` dari `HomePage` + `RepaintBoundary`. 4 optimasi diterapkan, 6 ditolak berbasis bukti pengukuran. | `fetchAll` saat ketik 5 huruf: **6 → 1**; rebuild `_SessionCards` saat token FCM berubah: **0**; jank frame: **1 → 0**; **80 test lulus** ([`performance-report.md`](11-week-11-performance-optimization/docs/performance-report.md)). |
| **Testing & QA** | 12 | Penambahan cakupan unit, widget, dan integration test (`integration_test/app_test.dart`) dengan fake repository & `InMemoryTokenStore` untuk alur deterministik login → daftar → pencarian. | **81 unit/widget test lulus** + **1 integration test lulus** pada perangkat `24094RAD4G` (`EE55Y5TSMN65TWAI`). |
| **CI/CD Automation** | 13 | Pipeline multi-job di [`.github/workflows/ci.yml`](.github/workflows/ci.yml) (Flutter `3.47.5`, cache, `concurrency`, `contents: read`), pemulihan `google-services.json` dari secret `GOOGLE_SERVICES_JSON`, dan unggah artefak `android-builds` (APK + AAB). | Run Actions hijau (termasuk run `46647708670` untuk `1d7284b`), artefak APK + AAB otomatis. |
| **Deployment & Monitoring** | 14 | Kandidat rilis `1.2.0+3`, dukungan `android/key.properties` (upload keystore lokal dengan fallback debug untuk CI), integrasi **Firebase Crashlytics** & **Firebase Analytics** terisolasi di `features/monitoring/` dengan sanitasi PII & flag build `TELEMETRY_DEBUG`. | **90 test lulus**; build signed `app-release.aab` (`51.6 MB`) & `app-release.apk` (`51.7 MB`); uji 3 skenario telemetry di perangkat `24094RAD4G` (Android 16) tercatat di [`release-report.md`](14-week-14-deployment-monitoring/docs/release-report.md). |
| **Secure Mobile Dev** | 15 | Audit OWASP Mobile Top 10 (2024), 5 perbaikan hardening nyata (`SEC-001`–`SEC-005`): `allowBackup="false"`, `usesCleartextTraffic="false"`, `network_security_config.xml`, validasi HTTPS + `API_BASE_URL` + adapter *certificate pinning* di `api_client.dart`, `secure_logger.dart` (redaksi & nonaktif di release), `FLAG_SECURE` khusus release di `MainActivity.kt`, dan `--obfuscate --split-debug-info` di CI. | **99/99 test lulus** (termasuk 9 uji keamanan negatif), `flutter analyze --fatal-infos` **0 issue**, audit dependensi, serta [`threat-model.md`](15-week-15-secure-mobile-development/docs/threat-model.md), [`security-review.md`](15-week-15-secure-mobile-development/docs/security-review.md), & [`risk-register.md`](15-week-15-secure-mobile-development/docs/risk-register.md). |

### Pertumbuhan Kualitas & Cakupan Pengujian (`campus_notify`)

```text
Week 7  (Clean Arch)     : 43 test lulus
Week 8  (Code Review)    : 48 test lulus
Week 9  (Search + AI)    : 71 test lulus
Week 10 (OCR branch)     : 80 test lulus
Week 11 (Performance)    : 80 test lulus
Week 12 (QA + Device)    : 81 test lulus + 1 integration test perangkat
Week 14 (Monitoring)     : 90 test lulus
Week 15 (Security)       : 99 test lulus (dart format bersih, analyze --fatal-infos 0 issue)
```

---

## 3. Ringkasan Proyek Eksplorasi Dasar (Minggu 1–5)

| Minggu | Aplikasi | Konsep Utama yang Diterapkan | Verifikasi |
| :---: | --- | --- | --- |
| 01 | Profil Mahasiswa ([`01-week-1-...`](01-week-1-mobile-development-ecosystem-flutter-refresh)) | Struktur proyek Flutter, UI deklaratif, hot reload vs hot restart. | Screenshot perangkat & desktop. |
| 02 | `responsive_dashboard` ([`02-week-2-...`](02-week-2-declarative-ui-responsive-design/responsive_dashboard)) | `LayoutBuilder` (breakpoint 700 px: 1 vs 2 kolom), Material 3 light/dark mode, `CupertinoSwitch`, label aksesibilitas `Semantics`. | Perbandingan layout & screenshot. |
| 03 | `week3_navigation` & `week3_todo` ([`03-week-3-...`](03-week-3-navigation-state-management)) | `GoRouter` (`context.go` vs `context.push`, `NavigationBar`), Riverpod 3 `Notifier`/`AsyncNotifier`, `AsyncValue` (`loading`/`error`/`data`). | `flutter analyze` bersih; 5 test lulus. |
| 04 | `week4_api` ([`04-week-4-...`](04-week-4-networking-rest-api/week4_api)) | `Dio` + repository pattern (`UI -> Provider -> Repository -> Dio`), pagination tanpa request ganda, pemetaan `DioException` ramah pengguna, 4 state UI. | `flutter analyze` bersih; 8 test lulus + 3 uji skenario error. |
| 05 | `week5_offline_notes` ([`05-week-5-...`](05-week-5-local-storage-offline-first/week5_offline_notes)) | CRUD `sqflite`, preferensi `shared_preferences`, pola *cache-first* API, antrean sinkronisasi berbasis flag *dirty*. | `flutter analyze` bersih; 14 test lulus; build & uji perangkat Android. |

---

## 4. Peta Dokumen Teknis & Artefak Pembelajaran

- **Arsitektur & Refactor (Minggu 7):** [`refactor-map.md`](07-week-7-clean-architecture/docs/refactor-map.md), [`verification-grep.md`](07-week-7-clean-architecture/docs/verification-grep.md), [`ai-challenge.md`](07-week-7-clean-architecture/docs/ai-challenge.md)
- **Review & Kolaborasi (Minggu 8):** [`review-checklist.md`](08-week-8-mid-project-review/docs/review-checklist.md), [`ai-review-vs-keputusan.md`](08-week-8-mid-project-review/docs/ai-review-vs-keputusan.md)
- **Penggunaan AI Terverifikasi (Minggu 9–10):** [`09-week-9-.../docs/ai-log.md`](09-week-9-ai-assisted-development/docs/ai-log.md), [`10-week-10-.../docs/ai-log.md`](10-week-10-ai-feature-integration/docs/ai-log.md)
- **Profiling & Performa (Minggu 11):** [`performance-findings.md`](11-week-11-performance-optimization/docs/performance-findings.md), [`performance-report.md`](11-week-11-performance-optimization/docs/performance-report.md)
- **Rilis Beta & Telemetry (Minggu 14):** [`release-report.md`](14-week-14-deployment-monitoring/docs/release-report.md)
- **Keamanan & Manajemen Risiko (Minggu 15):** [`threat-model.md`](15-week-15-secure-mobile-development/docs/threat-model.md), [`security-review.md`](15-week-15-secure-mobile-development/docs/security-review.md), [`risk-register.md`](15-week-15-secure-mobile-development/docs/risk-register.md)

---

## 5. Kompetensi & Teknologi yang Dikuasai

- **UI & Navigasi:** Flutter Material 3, responsive layout (`LayoutBuilder`), `Semantics`, `GoRouter` (route guard & deep link).
- **State & Arsitektur:** Riverpod 3 (`Provider`, `Notifier`, `AsyncNotifier`, `FutureProvider`), *feature-first* Clean Architecture, Dependency Inversion & pengujian dengan fake.
- **Data, Jaringan, & AI:** `Dio` (interceptor 401 refresh, error mapping, *certificate pinning*), `sqflite`, `shared_preferences`, `flutter_secure_storage`, integrasi REST LLM/Vision API (OpenRouter) dengan batasan privasi.
- **Kualitas, DevOps, & Monitoring:** Unit/widget/integration testing, DevTools profiling, Git Flow & PR review, GitHub Actions CI/CD, Android release signing & obfuscation, Firebase Cloud Messaging, Crashlytics, dan Analytics.
- **Keamanan Aplikasi Mobile:** Threat modeling & OWASP Mobile Top 10 (2024), Android `network_security_config`, `FLAG_SECURE`, redaksi log release-safe, higiene secrets, audit dependensi, dan risk register.

---

## 6. Keterbatasan yang Dicatat & Rencana Tindak Lanjut

Keterbatasan saat ini didokumentasikan secara transparan (tanpa mengklaim bukti yang belum dijalankan):
1. **Backend produksi belum tersedia:** `campus_notify` memakai `MockAuthRepository` dan `MockAnnouncementRepository` untuk autentikasi serta pengumuman; *certificate pinning* live (`RSK-01`) dan pencabutan token di server (`RSK-02`) ditunda sampai backend nyata tersedia.
2. **Distribusi & verifikasi dashboard Firebase:** 3 skenario telemetry sudah diverifikasi langsung di perangkat `24094RAD4G` (termasuk logcat `FirebaseCrashlyticsTestCrash`), namun unggahan ke Firebase App Distribution dan tangkapan layar dashboard Crashlytics/Analytics Console belum diselesaikan.
3. **Penggabungan fitur OCR:** fitur *Pindai Pengumuman* (Minggu 10) saat ini masih hidup di salinan `10-week-10-ai-feature-integration/campus_notify` dan belum digabung ke baseline utama `11-week-11-performance-optimization/campus_notify`.
4. **Rilis ke branch `main`:** penyelarasan akhir dari `develop` ke `main` dan pembuatan tag rilis dilakukan setelah integrasi fitur serta verifikasi rilis yang diperlukan selesai.
