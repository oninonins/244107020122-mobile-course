import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/firebase_telemetry_reporter.dart';
import '../../domain/repositories/telemetry_reporter.dart';

/// Satu-satunya titik pembuatan [FirebaseTelemetryReporter].
///
/// Lapisan UI hanya membaca [telemetryReporterProvider] bertipe
/// [TelemetryReporter] agar tidak mengimpor plugin Firebase secara langsung dan
/// mudah diganti fake di pengujian.
final telemetryReporterProvider = Provider<TelemetryReporter>((ref) {
  return FirebaseTelemetryReporter();
});
