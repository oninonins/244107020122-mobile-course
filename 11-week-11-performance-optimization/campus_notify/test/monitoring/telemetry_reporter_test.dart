import 'package:campus_notify/features/monitoring/domain/repositories/telemetry_reporter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('isValidAnalyticsEventName', () {
    test('menerima nama event snake_case sesuai aturan Firebase Analytics', () {
      expect(isValidAnalyticsEventName('beta_feedback_sent'), isTrue);
      expect(isValidAnalyticsEventName('announcement_menu_opened'), isTrue);
      expect(isValidAnalyticsEventName('a1_b2'), isTrue);
    });

    test(
      'menolak nama event kosong, huruf besar, spasi, atau terlalu panjang',
      () {
        expect(isValidAnalyticsEventName(''), isFalse);
        expect(isValidAnalyticsEventName('BetaFeedback'), isFalse);
        expect(isValidAnalyticsEventName('beta feedback'), isFalse);
        expect(isValidAnalyticsEventName('1event'), isFalse);
        expect(isValidAnalyticsEventName('a' * 41), isFalse);
      },
    );
  });

  group('sanitizeTelemetryParameters', () {
    test('mempertahankan parameter aman dan mengonversi bool ke string', () {
      final result = sanitizeTelemetryParameters({
        'screen_name': 'home',
        'retry_count': 2,
        'is_beta': true,
      });

      expect(result, {
        'screen_name': 'home',
        'retry_count': 2,
        'is_beta': 'true',
      });
    });

    test('membuang seluruh key sensitif (PII, token, kredensial)', () {
      final result = sanitizeTelemetryParameters({
        'screen_name': 'home',
        'email': 'mhs@polinema.ac.id',
        'access_token': 'abc123',
        'password': 'rahasia123',
        'authorization': 'Bearer xyz',
        'user_id': '244107020122',
        'session_key': 'sess-99',
      });

      expect(result, {'screen_name': 'home'});
    });

    test(
      'membuang nilai yang menyerupai email atau JWT walau key tampak aman',
      () {
        final result = sanitizeTelemetryParameters({
          'target': 'announcement_list',
          'note': 'kontak mhs@polinema.ac.id',
          'header': 'Bearer secret-token',
          'payload': 'eyJhbGciOiJIUzI1NiJ9.payload.sig',
        });

        expect(result, {'target': 'announcement_list'});
      },
    );

    test('mengembalikan map kosong untuk input null atau kosong', () {
      expect(sanitizeTelemetryParameters(null), isEmpty);
      expect(sanitizeTelemetryParameters({}), isEmpty);
    });
  });
}
