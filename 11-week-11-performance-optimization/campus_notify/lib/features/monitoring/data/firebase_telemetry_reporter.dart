import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../domain/repositories/telemetry_reporter.dart';
import '../telemetry_debug.dart';

/// Memasang global error handler Crashlytics setelah `Firebase.initializeApp()`
/// selesai pada `main()`.
///
/// Menangkap error sinkron di framework Flutter (`FlutterError.onError`) dan
/// error asinkron di luar zona Flutter (`PlatformDispatcher.instance.onError`).
void configureCrashlyticsErrorHandlers() {
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    unawaited(
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true),
    );
    return true;
  };
}

/// Implementasi [TelemetryReporter] menggunakan Firebase Analytics dan
/// Firebase Crashlytics.
class FirebaseTelemetryReporter implements TelemetryReporter {
  @override
  Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
  }) async {
    if (!isValidAnalyticsEventName(name)) {
      debugPrint('[telemetry] nama event tidak valid: $name');
      return;
    }

    final sanitized = sanitizeTelemetryParameters(parameters);
    try {
      await FirebaseAnalytics.instance.logEvent(
        name: name,
        parameters: sanitized.isEmpty ? null : sanitized,
      );
    } on Object catch (error) {
      // Kegagalan telemetry tidak boleh menjatuhkan aplikasi, termasuk di unit
      // test saat plugin Firebase native tidak terdaftar.
      debugPrint('[telemetry] gagal mencatat event $name: $error');
    }
  }

  @override
  Future<void> recordNonFatal(
    Object error,
    StackTrace stack, {
    String? reason,
  }) async {
    try {
      await FirebaseCrashlytics.instance.recordError(
        error,
        stack,
        reason: reason,
        fatal: false,
      );
    } on Object catch (err) {
      debugPrint('[telemetry] gagal mengirim non-fatal error: $err');
    }
  }

  @override
  void triggerTestCrash() {
    if (!telemetryDebugEnabled) {
      debugPrint('[telemetry] uji crash dinonaktifkan pada build ini');
      return;
    }
    FirebaseCrashlytics.instance.crash();
  }
}
