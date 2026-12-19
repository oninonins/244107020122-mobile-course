# Portofolio Pemrograman Mobile — 244107020122

Repository portofolio praktikum dan pengembangan aplikasi **Pemrograman Mobile** (Semester 5), Program Studi **D4 Teknik Informatika**, Jurusan Teknologi Informasi, **Politeknik Negeri Malang**.

- **Nama:** Farrelino Athaillah Ribera
- **NIM:** `244107020122`
- **Repository:** [oninonins/244107020122-mobile-course](https://github.com/oninonins/244107020122-mobile-course)
- **Ringkasan Portofolio Teknis:** [`portfolio-summary.md`](portfolio-summary.md)

---

## Aplikasi Utama: Campus Notify

Mulai Minggu 6 hingga Minggu 15, proyek utama yang dikembangkan secara bertahap adalah **Campus Notify** — aplikasi pengumuman kampus berbasis Flutter dengan autentikasi token aman, notifikasi push Firebase Cloud Messaging (FCM), arsitektur *feature-first* Clean Architecture, pencarian pengumuman teroptimasi, monitoring Crashlytics & Analytics, serta *security hardening*.

- **Lokasi kode terbaru (baseline aktif):** [`11-week-11-performance-optimization/campus_notify`](11-week-11-performance-optimization/campus_notify) (`version: 1.2.0+3`)
- **Cabang fitur OCR (AI vision):** [`10-week-10-ai-feature-integration/campus_notify`](10-week-10-ai-feature-integration/campus_notify) (fitur *Pindai Pengumuman* via OpenRouter)
- **Stack utama:** Flutter `3.47.5` / Dart `3.13.4`, `flutter_riverpod 3.x`, `go_router 18.x`, `dio 5.x`, `flutter_secure_storage 11.x`, `firebase_core`, `firebase_messaging`, `firebase_crashlytics`, `firebase_analytics`, `flutter_local_notifications`

---

## Daftar Mingguan (Minggu 1 – 15)

| Minggu | Topik | Proyek / Artefak Utama | Status |
| :---: | --- | --- | :---: |
| 01 | Mobile Development Ecosystem & Flutter Refresh | [`01-week-1-...`](01-week-1-mobile-development-ecosystem-flutter-refresh/README.md) — Aplikasi Profil Mahasiswa (`lib/main.dart`) | Selesai |
| 02 | Declarative UI & Responsive Design | [`02-week-2-...`](02-week-2-declarative-ui-responsive-design/README.md) — [`responsive_dashboard`](02-week-2-declarative-ui-responsive-design/responsive_dashboard) (`LayoutBuilder`, dark mode, `Semantics`) | Selesai |
| 03 | Navigation & State Management | [`03-week-3-...`](03-week-3-navigation-state-management/README.md) — [`week3_navigation`](03-week-3-navigation-state-management/week3_navigation), [`week3_todo`](03-week-3-navigation-state-management/week3_todo) (GoRouter + Riverpod `AsyncValue`) | Selesai |
| 04 | Networking & REST API | [`04-week-4-...`](04-week-4-networking-rest-api/README.md) — [`week4_api`](04-week-4-networking-rest-api/week4_api) (Dio, pagination, error handling ramah pengguna) | Selesai |
| 05 | Local Storage & Offline-First | [`05-week-5-...`](05-week-5-local-storage-offline-first/README.md) — [`week5_offline_notes`](05-week-5-local-storage-offline-first/week5_offline_notes) (`sqflite`, `shared_preferences`, cache-first & dirty sync) | Selesai |
| 06 | Authentication, Security & FCM | [`06-week-6-...`](06-week-6-authentication-security-fcm/README.md) — [`campus_notify`](06-week-6-authentication-security-fcm/campus_notify) (login guard, secure storage, refresh 401, FCM 3 state) | Selesai |
| 07 | Clean Architecture | [`07-week-7-...`](07-week-7-clean-architecture/README.md) — [`campus_notify`](07-week-7-clean-architecture/campus_notify) (refactor *feature-first* `presentation -> domain <- data`, 43 test) | Selesai |
| 08 | Mid Project Review & Code Review | [`08-week-8-...`](08-week-8-mid-project-review/README.md) — Git Flow, 4 PR review, CI dasar, checklist & AI review (48 test) | Selesai |
| 09 | AI-Assisted Development | [`09-week-9-...`](09-week-9-ai-assisted-development/README.md) — [`campus_notify`](09-week-9-ai-assisted-development/campus_notify) (fitur pencarian pengumuman + empty state, `docs/ai-log.md`, 71 test) | Selesai |
| 10 | AI Feature Integration | [`10-week-10-...`](10-week-10-ai-feature-integration/README.md) — [`campus_notify`](10-week-10-ai-feature-integration/campus_notify) (fitur OCR *Pindai Pengumuman* via OpenRouter, 80 test) | Selesai |
| 11 | Performance Optimization | [`11-week-11-...`](11-week-11-performance-optimization/README.md) — [`campus_notify`](11-week-11-performance-optimization/campus_notify) (cache daftar, debounce 300 ms, isolasi kartu FCM, 80 test) | Selesai |
| 12 | Testing & Quality Assurance | [`12-week-12-...`](12-week-12-testing-quality-assurance/README.md) — Unit, widget, dan integration test di perangkat `24094RAD4G` (81 test + 1 integration test) | Selesai |
| 13 | CI/CD & Automation | [`13-week-13-...`](13-week-13-ci-cd-automation/README.md) — [`.github/workflows/ci.yml`](.github/workflows/ci.yml) (verifikasi multi-minggu + build APK/AAB otomatis) | Selesai |
| 14 | Deployment & Monitoring | [`14-week-14-...`](14-week-14-deployment-monitoring/README.md) — Kandidat `1.2.0+3`, upload keystore, Crashlytics & Analytics, [`docs/release-report.md`](14-week-14-deployment-monitoring/docs/release-report.md) (90 test) | Selesai (uji perangkat selesai; unggah App Distribution ditunda) |
| 15 | Secure Mobile Development | [`15-week-15-...`](15-week-15-secure-mobile-development/README.md) — Threat model, 5 hardening (`SEC-001`–`SEC-005`), risk register, 9 uji negatif (99 test) | Selesai |

---

## Struktur Direktori

```text
244107020122-mobile-course/
├── .github/workflows/ci.yml                 # Pipeline CI: verify week 7, 9, 10, 11 + build obfuscated APK & AAB
├── 01-week-1-...  s.d.  05-week-5-...       # Aplikasi eksplorasi dasar Flutter (UI, state, API, offline-first)
├── 06-week-6-...  s.d.  11-week-11-...      # Evolusi aplikasi utama campus_notify (auth, clean arch, AI, perf)
├── 12-week-12-... s.d.  15-week-15-...      # Laporan QA, CI/CD, Deployment/Monitoring, dan Security (target: campus_notify W11)
├── notes/                                   # Direktori catatan belajar, refleksi, dan sumber daya
├── portfolio-summary.md                     # Ringkasan teknis & pencapaian portofolio lintas semester
└── README.md                                # Dokumen ini
```

---

## Cara Menjalankan Proyek Utama (`campus_notify`)

Jalankan dari direktori proyek terbaru:

```bash
cd 11-week-11-performance-optimization/campus_notify
flutter pub get
```

### Konfigurasi Lokal (Tidak di-commit ke Git)
File berikut sengaja diabaikan di `android/.gitignore` demi keamanan:
- `android/app/google-services.json` — salin dari Firebase Console untuk proyek Android `com.example.campus_notify` (di CI dipulihkan dari GitHub Secret `GOOGLE_SERVICES_JSON`).
- `android/key.properties` dan `android/app/upload-keystore.jks` — opsional untuk release signing lokal; bila tidak ada, Gradle jatuh kembali ke `debug` signing.

### Pemeriksaan & Pengujian Lokal

```bash
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --fatal-infos
flutter test --coverage
```

### Menjalankan & Membangun Build Release

```bash
# Menjalankan aplikasi (opsional: ubah API_BASE_URL dengan HTTPS yang valid)
flutter run --dart-define=API_BASE_URL=https://example-campus-api.test

# Build release obfuscated (tambahkan --dart-define=TELEMETRY_DEBUG=true khusus build verifikasi beta)
flutter build apk --release --obfuscate --split-debug-info=build/symbols
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
```

**Akun demo:** email apa saja berformat email valid (mis. `mhs@polinema.ac.id`) dengan kata sandi minimal 6 karakter.

---

## Pipeline CI/CD

Workflow [`.github/workflows/ci.yml`](.github/workflows/ci.yml) berjalan otomatis pada `push` (`develop`), `pull_request` (`develop`, `main`), dan `workflow_dispatch`:

- `verify-week-7`, `verify-week-9`, `verify-week-10`: `flutter pub get`, `dart format --output=none --set-exit-if-changed`, `flutter analyze`, `flutter test`.
- `verify-week-11`: `dart format` (`lib`, `test`, `integration_test`), `flutter analyze --fatal-infos`, dan `flutter test --coverage` (**99/99 test lulus**).
- `build-week-11` (hanya `push` / `workflow_dispatch`, bukan PR fork): memulihkan `google-services.json` dari secret `GOOGLE_SERVICES_JSON`, membangun APK & AAB release dengan `--obfuscate --split-debug-info=build/symbols`, lalu mengunggah artefak `android-builds`.
