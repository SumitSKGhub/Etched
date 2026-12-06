import 'package:bloc/bloc.dart';

import '../core/bloc/app_bloc_observer.dart';
import '../core/monitoring/analytics_service.dart';
import '../core/monitoring/crash_reporter.dart';
import '../features/auth/presentation/bloc/auth_state.dart';
import '../features/contract_board/presentation/bloc/board_bloc.dart';
import '../features/contract_board/presentation/bloc/board_state.dart';
import '../features/token/presentation/bloc/send_token_state.dart';
import '../features/wallet/presentation/bloc/wallet_state.dart';

/// One analytics event with coarse, non-identifying parameters.
class AnalyticsEvent {
  const AnalyticsEvent(this.name, [this.parameters]);

  final String name;
  final Map<String, Object>? parameters;
}

/// Which analytics events a state change means. Pure function, easy to test.
///
/// Lives in `app/` because it knows several features; the features themselves
/// know nothing about analytics. Only state *types* are looked at, so no
/// address, hash, amount or message text can end up in an event.
List<AnalyticsEvent> analyticsEventsFor(Object bloc, Object? from, Object? to) {
  const token = {'kind': 'token'};
  const board = {'kind': 'board'};

  switch ((from, to)) {
    // Wallet
    case (_, WalletConnecting()) when from is! WalletConnecting:
      return const [AnalyticsEvent(AnalyticsEvents.walletConnectStarted)];
    case (WalletConnecting(), WalletConnected()):
      return const [AnalyticsEvent(AnalyticsEvents.walletConnectSucceeded)];
    case (WalletConnecting(), WalletError() || WalletWrongNetwork()):
      return const [AnalyticsEvent(AnalyticsEvents.walletConnectFailed)];

    // Login (restoring a saved session is Initial -> SignedIn, not counted)
    case (AuthSigningIn(), AuthSignedIn()):
      return const [AnalyticsEvent(AnalyticsEvents.siweLoginSucceeded)];

    // Token send
    case (_, SendConfirming()) when from is! SendConfirming:
      return const [AnalyticsEvent(AnalyticsEvents.txSent, token)];
    case (SendConfirming(), SendSucceeded()):
      return const [AnalyticsEvent(AnalyticsEvents.txConfirmed, token)];
    case (SendConfirming(), SendFailed()):
      return const [AnalyticsEvent(AnalyticsEvents.txFailed, token)];
  }

  // Board post (one state class, so look at its status field)
  if (bloc is BoardBloc && from is BoardState && to is BoardState) {
    if (from.postStatus != PostStatus.confirming &&
        to.postStatus == PostStatus.confirming) {
      return const [AnalyticsEvent(AnalyticsEvents.txSent, board)];
    }
    if (from.postStatus == PostStatus.confirming) {
      if (to.postStatus == PostStatus.success) {
        return const [
          AnalyticsEvent(AnalyticsEvents.messagePosted),
          AnalyticsEvent(AnalyticsEvents.txConfirmed, board),
        ];
      }
      if (to.postStatus == PostStatus.failed) {
        return const [AnalyticsEvent(AnalyticsEvents.txFailed, board)];
      }
    }
  }
  return const [];
}

/// The app-wide observer: the existing type-only logging, plus analytics
/// events from state changes and crash reports for Bloc errors.
class MonitoringBlocObserver extends AppBlocObserver {
  MonitoringBlocObserver({
    required this.analytics,
    required this.crashReporter,
  });

  final AnalyticsService analytics;
  final CrashReporter crashReporter;

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    for (final event in analyticsEventsFor(
      bloc,
      change.currentState,
      change.nextState,
    )) {
      // Fire and forget: analytics must never slow or break a flow.
      analytics
          .log(event.name, parameters: event.parameters)
          .catchError((Object _) {});
    }
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    super.onError(bloc, error, stackTrace);
    crashReporter.recordError(error, stackTrace).catchError((Object _) {});
  }
}
