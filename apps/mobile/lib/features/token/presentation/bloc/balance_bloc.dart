import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/get_eth_balance.dart';
import 'balance_event.dart';
import 'balance_state.dart';

class BalanceBloc extends Bloc<BalanceEvent, BalanceState> {
  BalanceBloc({required this._getEthBalance}) : super(const BalanceInitial()) {
    // restartable: a newer request cancels an older one still in flight, so a
    // slow response for a previous account cannot overwrite the current one.
    on<BalanceRequested>(_onRequested, transformer: restartable());
    on<BalanceCleared>((event, emit) => emit(const BalanceInitial()));
  }

  final GetEthBalance _getEthBalance;

  Future<void> _onRequested(
    BalanceRequested event,
    Emitter<BalanceState> emit,
  ) async {
    emit(const BalanceLoading());
    final result = await _getEthBalance(event.address);
    emit(result.when(ok: BalanceLoaded.new, err: BalanceError.new));
  }
}
