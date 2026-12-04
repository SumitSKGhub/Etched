import 'package:go_router/go_router.dart';

import 'home_page.dart';
import 'navigator_key.dart';

abstract final class AppRoutes {
  static const home = '/';
}

GoRouter createRouter() {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomePage(),
      ),
    ],
  );
}
