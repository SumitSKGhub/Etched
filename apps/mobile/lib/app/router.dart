import 'package:go_router/go_router.dart';

import 'home_page.dart';

abstract final class AppRoutes {
  static const home = '/';
}

GoRouter createRouter() {
  return GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomePage(),
      ),
    ],
  );
}
