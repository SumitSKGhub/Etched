import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import 'app/app.dart';
import 'app/navigator_key.dart';
import 'core/bloc/app_bloc_observer.dart';
import 'core/config/app_config.dart';
import 'core/di/service_locator.dart';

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

  // Errors thrown inside Flutter's framework (build, layout, paint).
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    // TODO(stage-8): report to Crashlytics.
  };

  // Errors outside the framework (async code, platform channels).
  PlatformDispatcher.instance.onError = (error, stack) {
    // Type only: an error's text can carry request details. The stack is
    // useful while developing and is only printed in debug builds.
    debugPrint('Uncaught error: ${error.runtimeType}');
    if (kDebugMode) debugPrintStack(stackTrace: stack);
    // TODO(stage-8): report to Crashlytics.
    return true;
  };

  // Local storage for the offline transaction history.
  await Hive.initFlutter();

  Bloc.observer = AppBlocObserver();
  setupLocator(
    config,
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
