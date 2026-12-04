import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/config/app_config.dart';

/// Shared startup for every flavor. Later steps add DI, BlocObserver and
/// crash reporting here, so all flavors boot the same way.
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

  runApp(EtchedApp(config: config));
}
