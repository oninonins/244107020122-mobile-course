import 'package:campus_notify/features/announcements/presentation/pages/home_page.dart';
import 'package:campus_notify/features/auth/data/datasources/secure_token_store.dart';
import 'package:campus_notify/features/auth/presentation/providers/auth_providers.dart';
import 'package:campus_notify/features/monitoring/domain/repositories/telemetry_reporter.dart';
import 'package:campus_notify/features/monitoring/presentation/providers/monitoring_providers.dart';
import 'package:campus_notify/features/notifications/presentation/providers/push_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../performance/rebuild_count_test.dart';

class FakeTelemetryReporter implements TelemetryReporter {
  final List<({String name, Map<String, Object>? parameters})> events = [];
  final List<({Object error, String? reason})> nonFatals = [];
  int fatalCrashCount = 0;

  @override
  Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
  }) async {
    events.add((name: name, parameters: parameters));
  }

  @override
  Future<void> recordNonFatal(
    Object error,
    StackTrace stack, {
    String? reason,
  }) async {
    nonFatals.add((error: error, reason: reason));
  }

  @override
  void triggerTestCrash() {
    fatalCrashCount++;
  }
}

Widget _buildHome(FakeTelemetryReporter telemetry) {
  final store = InMemoryTokenStore()
    ..access = 'mock-access-token-1234567890.sig'
    ..refresh = 'refresh:mhs@polinema.ac.id|1';

  return ProviderScope(
    overrides: [
      tokenStoreProvider.overrideWithValue(store),
      pushTokenSourceProvider.overrideWithValue(FakePushTokenSource()),
      topicSubscriptionProvider.overrideWithValue(FakeTopicSubscription()),
      deepLinkSourceProvider.overrideWithValue(FakeDeepLinkSource()),
      telemetryReporterProvider.overrideWithValue(telemetry),
    ],
    child: const MaterialApp(home: HomePage()),
  );
}

void main() {
  testWidgets(
    'tombol Analytics mencatat event beta_feedback_sent tanpa rebuild sesi',
    (tester) async {
      final telemetry = FakeTelemetryReporter();
      await tester.pumpWidget(_buildHome(telemetry));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('telemetry-send-event')),
        200,
      );
      await tester.pumpAndSettle();

      sessionCardsBuildCount = 0;

      await tester.tap(find.byKey(const Key('telemetry-send-event')));
      await tester.pumpAndSettle();

      expect(telemetry.events, hasLength(1));
      expect(telemetry.events.single.name, 'beta_feedback_sent');
      expect(telemetry.events.single.parameters, {'screen_name': 'home'});
      expect(find.text('Event beta_feedback_sent terkirim'), findsOneWidget);
      expect(sessionCardsBuildCount, 0);
    },
  );

  testWidgets('tombol non-fatal mengirim laporan error tanpa crash', (
    tester,
  ) async {
    final telemetry = FakeTelemetryReporter();
    await tester.pumpWidget(_buildHome(telemetry));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('telemetry-non-fatal')),
      200,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('telemetry-non-fatal')));
    await tester.pumpAndSettle();

    expect(telemetry.nonFatals, hasLength(1));
    expect(telemetry.nonFatals.single.error, isA<StateError>());
    expect(
      telemetry.nonFatals.single.reason,
      'Verifikasi Crashlytics Minggu 14',
    );
    expect(
      find.text('Error non-fatal terkirim ke Crashlytics'),
      findsOneWidget,
    );
  });

  testWidgets('uji crash fatal meminta konfirmasi sebelum memicu crash', (
    tester,
  ) async {
    final telemetry = FakeTelemetryReporter();
    await tester.pumpWidget(_buildHome(telemetry));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('telemetry-fatal-crash')),
      200,
    );
    await tester.pumpAndSettle();

    // Batal tidak memicu crash.
    await tester.tap(find.byKey(const Key('telemetry-fatal-crash')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('telemetry-crash-cancel')));
    await tester.pumpAndSettle();
    expect(telemetry.fatalCrashCount, 0);

    // Konfirmasi baru memicu crash.
    await tester.tap(find.byKey(const Key('telemetry-fatal-crash')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('telemetry-crash-confirm')));
    await tester.pumpAndSettle();
    expect(telemetry.fatalCrashCount, 1);
  });
}
