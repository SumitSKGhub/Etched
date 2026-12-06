import 'package:go_router/go_router.dart';

import '../features/contract_board/presentation/pages/board_page.dart';
import '../features/token/presentation/pages/send_page.dart';
import 'home_page.dart';
import 'navigator_key.dart';

abstract final class AppRoutes {
  static const home = '/';
  static const board = '/board';
  static const send = '/send';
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
      GoRoute(
        path: AppRoutes.board,
        builder: (context, state) => const BoardPage(),
      ),
      GoRoute(
        path: AppRoutes.send,
        builder: (context, state) => SendPage(args: state.extra! as SendArgs),
      ),
    ],
  );
}
