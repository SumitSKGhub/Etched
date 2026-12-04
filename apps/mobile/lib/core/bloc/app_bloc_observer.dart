import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';

/// Single place that sees every Bloc/Cubit event, state change and error.
/// Logs only the type names, never payloads, so no secrets or personal data
/// can leak into logs. Stage 8 will forward errors to Crashlytics.
class AppBlocObserver extends BlocObserver {
  @override
  void onEvent(Bloc<dynamic, dynamic> bloc, Object? event) {
    super.onEvent(bloc, event);
    debugPrint('[bloc] ${bloc.runtimeType} event: ${event.runtimeType}');
  }

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    debugPrint(
      '[bloc] ${bloc.runtimeType} state: '
      '${change.currentState.runtimeType} -> ${change.nextState.runtimeType}',
    );
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    debugPrint('[bloc] ${bloc.runtimeType} error: ${error.runtimeType}');
    super.onError(bloc, error, stackTrace);
  }
}
