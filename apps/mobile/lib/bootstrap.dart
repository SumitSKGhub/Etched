import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/bloc/app_bloc_observer.dart';
import 'core/config/app_config.dart';
import 'core/di/service_locator.dart';

/// Shared startup for every flavor. Later steps add crash reporting and
/// feature registrations here, so all flavors boot the same way.
Future<void> bootstrap(AppConfig config) async {
  WidgetsFlutterBinding.ensureInitialized();

  // Errors thrown inside Flutter's framework (build, layout, paint).
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    // TODO(stage-8): report to Crashlytics.
  };

  // Errors outside the framework (async code, platform channels).
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught error: $error\n$stack');
    // TODO(stage-8): report to Crashlytics.
    return true;
  };

  Bloc.observer = AppBlocObserver();
  setupLocator(config);

  runApp(EtchedApp(config: config));
}
