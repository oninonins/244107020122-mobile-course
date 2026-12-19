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

`pubspec.yaml` sekarang memakai `version: 1.2.0+3`.

- `1.1.0` menandai fitur pengujian dan CI baru.
- `1.2.0+3` adalah versi terkini setelah fitur monitoring dan signing Minggu 14 ditambahkan.
- `+3` adalah build number. Naikkan setiap kali mengunggah build baru.
- Tag rilis yang disarankan: `v1.2.0-beta.1`, dibuat hanya pada commit yang sudah lulus pipeline dan verifikasi perangkat.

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

Secret `GOOGLE_SERVICES_JSON` sudah terpasang di repository ini. Isinya berasal dari `android/app/google-services.json` lokal yang diubah ke base64, dan file aslinya tetap tidak masuk repository.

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

| Run | Commit | Hasil |
| --- | --- | --- |
| [45569444283](https://github.com/oninonins/244107020122-mobile-course/actions/runs/45569444283) | `9a7262a` | Semua job hijau, tetapi build di-skip karena secret belum ada. |
| [45569911014](https://github.com/oninonins/244107020122-mobile-course/actions/runs/45569911014) | `9a7262a` | Semua job hijau, APK dan AAB berhasil dibangun dan diunggah. Artefak sudah kedaluwarsa. |
| [46647708670](https://github.com/oninonins/244107020122-mobile-course/actions/runs/46647708670) | `1d7284b` | Run terbaru. Semua job hijau, artefak `android-builds` tersedia sampai 8 Desember 2026. |

Run terbaru (`push` pada branch `develop`):

- `week 7`, `week 9`, `week 10`, `week 11`: format, analyze, dan test lulus.
- `week 11 build APK + AAB`: `Tulis google-services.json dari secret`, `Build APK release`, `Build AAB release`, dan `Unggah artefak Android` semuanya `success`.
- Artefak: `android-builds`, 79.273.885 byte (sekitar 76 MB), kedaluwarsa 8 Desember 2026.

Artefak dapat diunduh dari halaman run pada tab **Actions**, atau dengan:

```bash
gh run download 46647708670 -n android-builds
```

Artefak CI memakai fallback debug signing karena runner tidak punya `key.properties`. Artefak itu hanya untuk verifikasi build, bukan untuk distribusi beta. Kandidat distribusi adalah APK/AAB hasil build lokal yang ditandatangani upload keystore (lihat laporan Minggu 14).

Pemeriksaan lokal terakhir: `dart format` bersih, `flutter analyze --fatal-infos` tanpa temuan, `flutter test --coverage` lulus 90 test.

## Risiko keamanan yang belum ditangani

- Release lokal memakai upload keystore bila `android/key.properties` tersedia; tanpa file itu, build jatuh ke debug signing. Runner CI tidak memiliki keystore, jadi artefak CI selalu debug-signed.
- Secret `GOOGLE_SERVICES_JSON` berisi konfigurasi Firebase dan harus dirotasi bila bocor. Akses ke secret perlu dibatasi pada workflow rilis.
- Nilai `--dart-define` dikompilasi ke aplikasi, jadi bukan tempat menyimpan credential. Flag `TELEMETRY_DEBUG` hanya mengaktifkan kartu debug, bukan rahasia.
- Workflow ini belum mengunggah ke Play Store dan belum menandatangani rilis secara resmi.

## Refleksi

### Masalah apa yang ditemukan otomatis sebelum perubahan di-merge?

Format yang tidak konsisten, error analisis statis, dan test yang gagal. `--fatal-infos` juga menahan info lint yang biasanya terlewat saat pemeriksaan manual. Pada Minggu 12, format test yang baru ditambahkan sempat gagal dan langsung tertangkap oleh pemeriksaan format.

### Informasi apa yang dibutuhkan untuk menyelidiki build yang gagal?

Nama job dan step yang gagal, log perintah, versi Flutter, commit yang memicu run, serta artefak atau pesan error dari langkah build. Semua itu tersedia di tab **Actions** pada run terkait.

### Bagian mana yang masih perlu persetujuan manual sebelum rilis?

Signing rilis dengan keystore produksi, peninjauan izin aplikasi, konfigurasi Firebase untuk lingkungan rilis, dan pengujian pada perangkat sungguhan. Artefak dari CI hanya untuk uji internal.
