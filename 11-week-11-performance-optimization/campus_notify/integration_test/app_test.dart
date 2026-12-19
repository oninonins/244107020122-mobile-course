import 'package:campus_notify/features/auth/data/datasources/secure_token_store.dart';
import 'package:campus_notify/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:campus_notify/features/auth/presentation/providers/auth_providers.dart';
import 'package:campus_notify/features/announcements/presentation/providers/announcement_providers.dart';
import 'package:campus_notify/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('user login and search announcements', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
          authRepositoryProvider.overrideWithValue(MockAuthRepository()),
          debounceDurationProvider.overrideWithValue(Duration.zero),
        ],
        child: const app.CampusNotifyApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('login-email')),
      'mhs@polinema.ac.id',
    );
    await tester.enterText(
      find.byKey(const Key('login-password')),
      'rahasia123',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('home-logout')), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('home-announcement-list')),
      200,
    );
    await tester.tap(find.byKey(const Key('home-announcement-list')));
    await tester.pumpAndSettle();

    expect(find.text('Pendaftaran UTS dibuka'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('search-field')), 'JADWAL');
    await tester.pumpAndSettle();

    expect(find.text('Jadwal kuliah berubah'), findsOneWidget);
    expect(find.text('Pendaftaran UTS dibuka'), findsNothing);
  });
}
