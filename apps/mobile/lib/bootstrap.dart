import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import 'app/app.dart';
import 'app/monitoring_bloc_observer.dart';
import 'app/navigator_key.dart';
import 'core/config/app_config.dart';
import 'core/di/service_locator.dart';
import 'core/monitoring/monitoring.dart';

/// Shared startup for every flavor. Later steps add crash reporting and
/// feature registrations here, so all flavors boot the same way.
Future<void> bootstrap(AppConfig config) async {
  WidgetsFlutterBinding.ensureInitialized();

  // Fail loudly in debug if a build secret is missing, instead of a vague
  // connection error later. Run with --dart-define-from-file=config/dev.json
  if (kDebugMode && config.missingSecrets.isNotEmpty) {
    throw StateError(
      'Missing build config: ${config.missingSecrets.join(', ')}. '
      'Run with --dart-define-from-file=config/<flavor>.json',
    );
  }

  // Crash reporting, analytics and remote flags. Falls back to no-ops when
  // Firebase is not configured, so the app still runs without it.
  final monitoring = await Monitoring.initialize();

  // Errors thrown inside Flutter's framework (build, layout, paint).
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    monitoring.crashReporter.recordError(
      details.exception,
      details.stack,
      fatal: true,
    );
  };

  // Errors outside the framework (async code, platform channels).
  PlatformDispatcher.instance.onError = (error, stack) {
    // Type only: an error's text can carry request details. The stack is
    // useful while developing and is only printed in debug builds.
    debugPrint('Uncaught error: ${error.runtimeType}');
    if (kDebugMode) debugPrintStack(stackTrace: stack);
    monitoring.crashReporter.recordError(error, stack, fatal: true);
    return true;
  };

  // Local storage for the offline transaction history.
  await Hive.initFlutter();

  Bloc.observer = MonitoringBlocObserver(
    analytics: monitoring.analytics,
    crashReporter: monitoring.crashReporter,
  );
  // Fetch remote flags in the background; defaults apply until it returns.
  unawaited(monitoring.flags.refresh());

  setupLocator(
    config,
    monitoring: monitoring,
    contextProvider: () {
      final overlay = rootNavigatorKey.currentState?.overlay;
      if (overlay == null) {
        throw StateError('Navigator is not ready yet.');
      }
      return overlay.context;
    },
  );

  runApp(EtchedApp(config: config));
}
