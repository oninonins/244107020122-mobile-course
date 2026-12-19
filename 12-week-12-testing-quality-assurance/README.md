# Minggu 12 — Pengujian dan Jaminan Kualitas

Project yang diuji: [`campus_notify`](../11-week-11-performance-optimization/campus_notify), aplikasi Flutter dari Minggu 11.

## Skenario pengujian

| Jenis | Skenario | Pemeriksaan |
| --- | --- | --- |
| Unit | Login dengan email dan kata sandi valid | Session berhasil diteruskan dari fake repository. |
| Unit | Email kosong/tidak valid dan kata sandi kosong/terlalu pendek | Validasi mengembalikan failure tanpa memanggil repository. |
| Unit | Repository login menolak kredensial atau menghasilkan kegagalan jaringan | Failure diteruskan tanpa exception. |
| Unit | Pencarian pengumuman berdasarkan judul dan isi | Hasil cocok tanpa membedakan huruf besar-kecil. |
| Widget | Form login menerima input tidak valid | Pesan validasi tampil dan login tidak berjalan. |
| Widget | Repository menolak login | SnackBar menampilkan pesan kegagalan. |
| Widget | Daftar pengumuman berhasil, kosong, dan gagal dimuat | UI menampilkan daftar atau pesan yang sesuai. |
| Integrasi | Login, buka daftar, lalu cari pengumuman | Navigasi, penyimpanan sesi palsu, pemuatan daftar, dan pencarian bekerja bersama. |

## Fake dan isolasi dependensi

- `FakeAuthRepository` menguji use case login tanpa server atau jaringan.
- `InMemoryTokenStore` mengganti secure storage saat menguji login serta route guard.
- `FakeAnnouncementRepository` menguji daftar dan keadaan error tanpa API.
- Integration test memakai `MockAuthRepository`, `InMemoryTokenStore`, dan durasi debounce nol agar alur deterministik.

## Perintah pemeriksaan

Jalankan dari direktori `11-week-11-performance-optimization/campus_notify`:

```bash
flutter test
flutter analyze
flutter test integration_test/app_test.dart -d <device_id>
flutter test --coverage
```

## Hasil

- `flutter test`: lulus, 81 test.
- `flutter analyze`: lulus, tidak ada temuan.
- Integration test: lulus pada perangkat `EE55Y5TSMN65TWAI`; 1 test berhasil.
- `flutter test --coverage`: belum dijalankan.

```bash
flutter test integration_test/app_test.dart -d <device_id>
```

Build menampilkan peringatan bahwa plugin `firebase_core` memakai Kotlin Gradle Plugin (KGP). APK tetap berhasil dibuat, dipasang, dan diuji.
Log juga menampilkan `[core/no-app] No Firebase App '[DEFAULT]' has been created` saat inisialisasi messaging. Aplikasi menangani kegagalan messaging tanpa menggagalkan integration test.

## Refleksi

### Bug apa yang paling mungkin terlewat tanpa pengujian yang ditulis?

Bug validasi login paling mungkin terlewat: email atau kata sandi tidak valid bisa diteruskan ke repository, atau error login tidak muncul sebagai pesan bagi pengguna. Pengujian pencarian juga menangkap bug seperti pencocokan yang peka huruf besar-kecil atau pencarian yang hanya memeriksa judul, bukan isi pengumuman.

### Bagian mana yang perlu fake, dan bagaimana fake membuat pengujian lebih konsisten?

Repository autentikasi dan pengumuman serta token store perlu diganti fake. Fake mengendalikan hasil sukses, input tidak valid, dan kegagalan tanpa jaringan, server, atau secure storage sungguhan. Karena hasil dan waktu respons dapat diprediksi, test tidak bergantung pada koneksi atau data eksternal.

### Apa perbedaan nilai pengujian widget dan pengujian integrasi pada fitur ini?

Widget test memeriksa satu halaman secara terisolasi: validasi form, pesan kegagalan, daftar pengumuman, serta interaksi pencarian. Test ini cepat menunjukkan bagian UI yang rusak. Integration test memeriksa alur utuh pada perangkat: login, navigasi ke daftar, pemuatan data, lalu pencarian. Test ini menangkap masalah sambungan antarbagian yang tidak terlihat dari widget test saja.
