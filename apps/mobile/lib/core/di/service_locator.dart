import 'package:get_it/get_it.dart';

import '../config/app_config.dart';

/// The app's dependency registry. Registered by hand in [setupLocator].
/// Features add their data sources, repositories and use cases here later;
/// tests register mocks instead.
final GetIt sl = GetIt.instance;

void setupLocator(AppConfig config) {
  sl.registerSingleton<AppConfig>(config);
}
