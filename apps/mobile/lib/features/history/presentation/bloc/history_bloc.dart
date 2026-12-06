import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../domain/usecases/clear_history.dart';
import '../../domain/usecases/get_history.dart';
import '../../domain/usecases/refresh_pending_transactions.dart';
import 'history_event.dart';
import 'history_state.dart';

class HistoryBloc extends Bloc<HistoryEvent, HistoryState> {
  HistoryBloc({
    required this._getHistory,
    required this._refreshPending,
    required this._clearHistory,
  }) : super(const HistoryState()) {
    // restartable: pulling to refresh again replaces a check still running.
    on<HistoryLoadRequested>(_onLoad, transformer: restartable());
    on<HistoryClearRequested>(_onClear);
  }

  final GetHistory _getHistory;
  final RefreshPendingTransactions _refreshPending;
  final ClearHistory _clearHistory;

  Future<void> _onLoad(
    HistoryLoadRequested event,
    Emitter<HistoryState> emit,
  ) async {
    // 1. Saved history first: it works with no network.
    final cached = await _getHistory(event.owner);
    emit(switch (cached) {
      Ok(:final value) => state.copyWith(
        records: value,
        hasLoaded: true,
        isRefreshing: true,
        clearFailure: true,
      ),
      Err(:final failure) => state.copyWith(
        hasLoaded: true,
        isRefreshing: true,
        failure: failure,
      ),
    });

    // 2. Ask the chain about pending ones. Offline is not fatal: the saved
    //    list stays and the failure is shown as a notice.
    final refreshed = await _refreshPending(event.owner);

    // 3. Reload so newly confirmed or failed statuses show.
    final latest = await _getHistory(event.owner);
    final records = switch (latest) {
      Ok(:final value) => value,
      Err() => state.records,
    };
    emit(
      state.copyWith(
        records: records,
        isRefreshing: false,
        failure: switch (refreshed) {
          Err(:final failure) => failure,
          Ok() => switch (latest) {
            Err(:final failure) => failure,
            Ok() => null,
          },
        },
        clearFailure: refreshed is Ok && latest is Ok,
      ),
    );
  }

  Future<void> _onClear(
    HistoryClearRequested event,
    Emitter<HistoryState> emit,
  ) async {
    final result = await _clearHistory(event.owner);
    emit(switch (result) {
      Ok() => const HistoryState(hasLoaded: true),
      Err(:final failure) => state.copyWith(failure: failure),
    });
  }
}
