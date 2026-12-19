import 'dart:io';
import 'dart:typed_data';

import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/core/secure_logger.dart';
import 'package:campus_notify/features/auth/data/api_client.dart';
import 'package:campus_notify/features/auth/data/datasources/secure_token_store.dart';
import 'package:campus_notify/features/auth/domain/entities/auth_session.dart';
import 'package:campus_notify/features/auth/domain/repositories/auth_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _CountingAuthRepository implements AuthRepository {
  _CountingAuthRepository({this.shouldSucceed = false});

  final bool shouldSucceed;
  int refreshCallCount = 0;

  @override
  Future<({AuthSession? session, Failure? failure})> login({
    required String email,
    required String password,
  }) async =>
      (session: null, failure: const AuthFailure('Tidak digunakan di test'));

  @override
  Future<({AuthSession? session, Failure? failure})> refresh(
    String refreshToken,
  ) async {
    refreshCallCount++;
    if (shouldSucceed) {
      return (
        session: const AuthSession(
          access: 'new-access-token',
          refresh: 'new-refresh-token',
        ),
        failure: null,
      );
    }
    return (
      session: null,
      failure: const AuthFailure('Refresh token dicabut server'),
    );
  }
}

class _StatusAdapter implements HttpClientAdapter {
  _StatusAdapter(this.statusCode);

  final int statusCode;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString('', statusCode);

  @override
  void close({bool force = false}) {}
}

void main() {
  group('redactSensitiveLog', () {
    test('menyamarkan email, Bearer token, JWT, dan key-value sensitif', () {
      const raw =
          'Gagal kirim ke mhs@polinema.ac.id header=Bearer abc-123_XYZ.99 '
          'jwt=eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjMifQ.sig '
          'password=rahasia123 fcm_token=tok999';

      final redacted = redactSensitiveLog(raw);

      expect(redacted, isNot(contains('mhs@polinema.ac.id')));
      expect(redacted, isNot(contains('abc-123_XYZ.99')));
      expect(redacted, isNot(contains('eyJhbGciOiJIUzI1NiJ9')));
      expect(redacted, isNot(contains('rahasia123')));
      expect(redacted, isNot(contains('tok999')));
      expect(redacted, contains('[REDACTED_EMAIL]'));
      expect(redacted, contains('Bearer [REDACTED]'));
      expect(redacted, contains('[REDACTED_JWT]'));
      expect(redacted, contains('password=[REDACTED]'));
      expect(redacted, contains('fcm_token=[REDACTED]'));
    });

    test('mempertahankan pesan diagnostik non-sensitif', () {
      const safe = '[FCM background] route=/pengumuman/3';
      expect(redactSensitiveLog(safe), safe);
    });
  });

  group('validateSecureBaseUrl & buildApiClient', () {
    test('menolak URL cleartext http:// dan URL tidak valid', () {
      expect(
        () => validateSecureBaseUrl('http://staging.example.ac.id'),
        throwsArgumentError,
      );
      expect(() => validateSecureBaseUrl('https://'), throwsArgumentError);
      expect(() => validateSecureBaseUrl('bukan-url'), throwsArgumentError);
    });

    test('menerima URL https:// yang valid', () {
      final uri = validateSecureBaseUrl('https://staging.example.ac.id');
      expect(uri.scheme, 'https');
      expect(uri.host, 'staging.example.ac.id');
    });

    test('buildApiClient menolak baseUrl http://', () {
      expect(
        () => buildApiClient(
          store: InMemoryTokenStore(),
          auth: _CountingAuthRepository(),
          baseUrl: 'http://insecure.example.test',
        ),
        throwsArgumentError,
      );
    });
  });

  group('configurePinnedHttpAdapter', () {
    test('menolak byte sertifikat kosong', () {
      expect(
        () => configurePinnedHttpAdapter(Dio(), const []),
        throwsArgumentError,
      );
    });

    test('menolak byte sertifikat PEM tidak valid dengan TlsException', () {
      expect(
        () => configurePinnedHttpAdapter(Dio(), 'bukan-pem-valid'.codeUnits),
        throwsA(isA<TlsException>()),
      );
    });
  });

  group('uji negatif respons 403 dan 401 pada API client', () {
    test(
      'respons 403 Forbidden tidak memicu refresh dan tidak menghapus sesi',
      () async {
        final store = InMemoryTokenStore()
          ..access = 'valid-access'
          ..refresh = 'valid-refresh';
        final auth = _CountingAuthRepository();
        var expiredCalled = false;

        final inner = Dio(BaseOptions(baseUrl: 'https://example-campus.test'))
          ..httpClientAdapter = _StatusAdapter(403);

        final dio = buildApiClient(
          store: store,
          auth: auth,
          inner: inner,
          onSessionExpired: () => expiredCalled = true,
        );

        await expectLater(
          dio.get<void>('/announcements/private'),
          throwsA(isA<DioException>()),
        );

        expect(auth.refreshCallCount, 0);
        expect(expiredCalled, isFalse);
        expect(await store.readAccess(), 'valid-access');
        expect(await store.readRefresh(), 'valid-refresh');
      },
    );

    test(
      'respons 401 saat refresh token dicabut menghapus seluruh token lokal',
      () async {
        final store = InMemoryTokenStore()
          ..access = 'expired-access'
          ..refresh = 'revoked-refresh';
        final auth = _CountingAuthRepository(shouldSucceed: false);
        var expiredCalled = false;

        final inner = Dio(BaseOptions(baseUrl: 'https://example-campus.test'))
          ..httpClientAdapter = _StatusAdapter(401);

        final dio = buildApiClient(
          store: store,
          auth: auth,
          inner: inner,
          onSessionExpired: () => expiredCalled = true,
        );

        await expectLater(
          dio.get<void>('/devices'),
          throwsA(isA<DioException>()),
        );

        expect(auth.refreshCallCount, 1);
        expect(expiredCalled, isTrue);
        expect(await store.readAccess(), isNull);
        expect(await store.readRefresh(), isNull);
      },
    );
  });
}
