import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../../../core/secure_logger.dart';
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
      secureDebugLog(
        '[telemetry] nama event tidak valid: $name',
        name: 'campus_notify.telemetry',
      );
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
      secureDebugLog(
        '[telemetry] gagal mencatat event $name: $error',
        name: 'campus_notify.telemetry',
      );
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
      secureDebugLog(
        '[telemetry] gagal mengirim non-fatal error: $err',
        name: 'campus_notify.telemetry',
      );
    }
  }

  @override
  void triggerTestCrash() {
    if (!telemetryDebugEnabled) {
      secureDebugLog(
        '[telemetry] uji crash dinonaktifkan pada build ini',
        name: 'campus_notify.telemetry',
      );
      return;
    }
    FirebaseCrashlytics.instance.crash();
  }
}
