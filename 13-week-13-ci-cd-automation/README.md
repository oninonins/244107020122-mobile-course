# Minggu 13 — CI/CD dan Otomatisasi

Project yang diuji: [`campus_notify`](../11-week-11-performance-optimization/campus_notify), aplikasi Flutter dari Minggu 11.

Pipeline ada di [`.github/workflows/ci.yml`](../.github/workflows/ci.yml).

## Alur pipeline

1. Commit atau pull request memicu workflow.
2. Runner menyiapkan Flutter `3.47.5` (stable) dengan cache.
3. Format, analisis statis, dan test dijalankan.
4. Jika lulus, APK dan AAB release dibangun lalu disimpan sebagai artefak.

## Job

| Job | Pemicu | Langkah |
| --- | --- | --- |
| `verify-week-7` | PR dan push | format, analyze, test |
| `verify-week-9` | PR dan push | format, analyze, test |
| `verify-week-10` | PR dan push | format, analyze, test |
| `verify-week-11` | PR dan push | `dart format --set-exit-if-changed lib test integration_test`, `flutter analyze --fatal-infos`, `flutter test --coverage` |
| `build-week-11` | push dan workflow_dispatch | build APK release, build AAB release, unggah artefak `android-builds` |

Job `build-week-11` bergantung pada `verify-week-11` dan tidak berjalan pada pull request. Pull request dari fork tidak mendapat akses GitHub Secrets, dan material Firebase tidak boleh dipakai di sana.

## Izin dan konkurensi

```yaml
permissions:
  contents: read

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true
```

Pipeline hanya membaca kode, jadi cukup `contents: read`. Run lama pada ref yang sama dibatalkan saat ada push baru.

## Versioning

`pubspec.yaml` sekarang memakai `version: 1.1.0+2`.

- `1.1.0` menandai fitur pengujian dan CI baru.
- `+2` adalah build number. Naikkan setiap kali mengunggah build baru.
- Tag rilis yang disarankan: `v1.1.0`, dibuat hanya pada commit yang sudah lulus pipeline.

## Konfigurasi Firebase di runner

`android/app/google-services.json` di-gitignore karena berisi konfigurasi Firebase milik mesin lokal. Plugin `com.google.gms.google-services` tetap diterapkan, jadi build Android di runner membutuhkan file itu.

Simpan isinya sebagai secret repository:

1. Buka **Settings → Secrets and variables → Actions**.
2. Buat secret `GOOGLE_SERVICES_JSON`.
3. Isi dengan hasil perintah berikut (base64 satu baris):

```bash
base64 -w 0 android/app/google-services.json
```

Workflow menulis ulang file itu dari secret sebelum build. Bila secret belum diset, job memberi peringatan dan melewati build Android; job verifikasi tetap hijau.

## Menjalankan pemeriksaan secara lokal

Jalankan dari direktori `11-week-11-performance-optimization/campus_notify`:

```bash
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --fatal-infos
flutter test --coverage
flutter build apk --release
flutter build appbundle --release
```

`dart format --output=none` tidak menulis file; ia hanya memeriksa. Untuk memperbaiki format, jalankan `dart format lib test integration_test` lalu tinjau perubahannya.

## Artefak

Setelah run berhasil, buka tab **Actions**, pilih run, lalu unduh artefak `android-builds`. Isinya:

- `app-release.apk` untuk instalasi dan uji internal.
- `app-release.aab` untuk alur distribusi Google Play.

Artefak disimpan 7 hari. Build sukses tidak berarti siap publikasi: signing, izin, dan pengujian perangkat tetap perlu ditinjau.

## Hasil run

- Commit pemicu: `3484f55` (dokumentasi Minggu 12), run pertama untuk pipeline ini menunggu push.
- Status: menunggu run pertama setelah workflow ini di-push.
- Artefak: menunggu run pertama.

Catat commit, status job, dan tautan run di sini setelah workflow dijalankan.

## Risiko keamanan yang belum ditangani

- Release masih memakai debug signing key (`android/app/build.gradle.kts`). Keystore produksi belum disiapkan.
- Secret `GOOGLE_SERVICES_JSON` belum tentu terpasang di repository; tanpa itu artefak Android tidak dihasilkan.
- Nilai `--dart-define` dikompilasi ke aplikasi, jadi bukan tempat menyimpan credential.
- Workflow ini belum mengunggah ke Play Store dan belum menandatangani rilis secara resmi.

## Refleksi

### Masalah apa yang ditemukan otomatis sebelum perubahan di-merge?

Format yang tidak konsisten, error analisis statis, dan test yang gagal. `--fatal-infos` juga menahan info lint yang biasanya terlewat saat pemeriksaan manual. Pada Minggu 12, format test yang baru ditambahkan sempat gagal dan langsung tertangkap oleh pemeriksaan format.

### Informasi apa yang dibutuhkan untuk menyelidiki build yang gagal?

Nama job dan step yang gagal, log perintah, versi Flutter, commit yang memicu run, serta artefak atau pesan error dari langkah build. Semua itu tersedia di tab **Actions** pada run terkait.

### Bagian mana yang masih perlu persetujuan manual sebelum rilis?

Signing rilis dengan keystore produksi, peninjauan izin aplikasi, konfigurasi Firebase untuk lingkungan rilis, dan pengujian pada perangkat sungguhan. Artefak dari CI hanya untuk uji internal.
