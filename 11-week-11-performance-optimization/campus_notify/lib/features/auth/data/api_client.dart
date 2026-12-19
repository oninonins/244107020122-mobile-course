import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import '../domain/repositories/auth_repository.dart';
import '../domain/repositories/token_store.dart';

/// Base URL API yang dikonfigurasi saat build melalui `--dart-define`.
///
/// Nilai ini adalah KONFIGURASI, bukan tempat menyimpan secret/API key karena
/// ikut terkompilasi ke binary aplikasi.
const defaultApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://example-campus-api.test',
);

/// Memastikan URL API memakai skema HTTPS dengan host yang valid agar lalu
/// lintas cleartext (`http://`) selalu ditolak.
Uri validateSecureBaseUrl(String baseUrl) {
  final uri = Uri.tryParse(baseUrl.trim());
  if (uri == null || uri.scheme.toLowerCase() != 'https' || uri.host.isEmpty) {
    throw ArgumentError.value(
      baseUrl,
      'baseUrl',
      'API base URL wajib menggunakan skema https:// dengan host yang valid.',
    );
  }
  return uri;
}

/// Memasang adapter HTTP dengan certificate pinning (CA/sertifikat tepercaya
/// tertentu saja) dan memastikan validasi sertifikat tidak pernah dimatikan.
void configurePinnedHttpAdapter(Dio dio, List<int> pinnedCaBytes) {
  if (pinnedCaBytes.isEmpty) {
    throw ArgumentError.value(
      pinnedCaBytes,
      'pinnedCaBytes',
      'Byte sertifikat CA untuk certificate pinning tidak boleh kosong.',
    );
  }
  final context = SecurityContext(withTrustedRoots: false)
    ..setTrustedCertificatesBytes(pinnedCaBytes);
  dio.httpClientAdapter = IOHttpClientAdapter(
    createHttpClient: () {
      final client = HttpClient(context: context);
      client.badCertificateCallback = (_, _, _) => false;
      return client;
    },
  );
}

/// Penanda pada `RequestOptions.extra` agar request yang sudah dicoba ulang
/// tidak diulang lagi. Tanpa ini endpoint yang selalu 401 akan loop.
const _retriedKey = 'auth_retried';

typedef SessionExpiredCallback = void Function();

/// Dipanggil setelah access token berhasil diperbarui oleh interceptor.
///
/// Ada karena secure storage punya dua penulis: `AuthNotifier.login()` dan
/// interceptor di file ini. Kartu debug membaca penyimpanan itu lewat provider
/// terpisah, jadi keduanya harus memberi tahu saat isinya berubah. Kalau hanya
/// jalur login yang memberi tahu, kartu debug menampilkan access token lama
/// setiap kali token diperbarui diam-diam saat menerima 401.
typedef SessionRenewedCallback = void Function();

/// Membangun [Dio] yang menempelkan `Authorization: Bearer <access>` pada
/// setiap request dan, saat menerima 401, menukar refresh token lalu mengulang
/// request tepat satu kali.
///
/// Hanya butuh dua kontrak domain ([TokenStore] dan [AuthRepository]), bukan
/// implementasi konkretnya. Itulah alasan kelas ini boleh dipakai dari
/// `features/notifications/data` tanpa menarik dependensi auth whole.
Dio buildApiClient({
  required TokenStore store,
  required AuthRepository auth,
  String baseUrl = defaultApiBaseUrl,
  List<int>? pinnedCaBytes,
  SessionExpiredCallback? onSessionExpired,
  SessionRenewedCallback? onSessionRenewed,
  Dio? inner,
}) {
  validateSecureBaseUrl(baseUrl);
  final dio = inner ?? Dio(BaseOptions(baseUrl: baseUrl));
  if (pinnedCaBytes != null) {
    configurePinnedHttpAdapter(dio, pinnedCaBytes);
  }

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final access = await store.readAccess();
        if (access != null) {
          options.headers['Authorization'] = 'Bearer $access';
        }
        handler.next(options);
      },
      onError: (e, handler) async {
        final request = e.requestOptions;
        if (e.response?.statusCode != 401 ||
            (request.extra[_retriedKey] as bool? ?? false)) {
          return handler.next(e);
        }

        final refresh = await store.readRefresh();
        if (refresh == null) {
          await _expire(store, onSessionExpired);
          return handler.next(e);
        }

        // `refresh()` mengembalikan record, jadi tidak ada exception yang perlu
        // ditangkap di sini — cukup periksa failure-nya.
        final renewed = await auth.refresh(refresh);
        if (renewed.session == null) {
          // Refresh ikut kedaluwarsa -> paksa login ulang.
          await _expire(store, onSessionExpired);
          return handler.next(e);
        }

        await store.save(
          access: renewed.session!.access,
          refresh: renewed.session!.refresh,
        );

        // Penyimpanan sudah berisi token baru. Pembaca lain perlu tahu.
        onSessionRenewed?.call();

        request.extra[_retriedKey] = true;
        request.headers['Authorization'] = 'Bearer ${renewed.session!.access}';
        final retry = await dio.fetch<dynamic>(request);
        return handler.resolve(retry);
      },
    ),
  );

  return dio;
}

Future<void> _expire(
  TokenStore store,
  SessionExpiredCallback? onSessionExpired,
) async {
  await store.clear();
  onSessionExpired?.call();
}
