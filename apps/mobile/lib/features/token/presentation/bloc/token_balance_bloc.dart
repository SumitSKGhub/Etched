import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/get_token_balance.dart';
import 'token_balance_event.dart';
import 'token_balance_state.dart';

class TokenBalanceBloc extends Bloc<TokenBalanceEvent, TokenBalanceState> {
  TokenBalanceBloc({required this._getTokenBalance})
    : super(const TokenBalanceInitial()) {
    // restartable: a newer request cancels an older one still in flight.
    on<TokenBalanceRequested>(_onRequested, transformer: restartable());
    on<TokenBalanceCleared>((event, emit) => emit(const TokenBalanceInitial()));
  }

  final GetTokenBalance _getTokenBalance;

  Future<void> _onRequested(
    TokenBalanceRequested event,
    Emitter<TokenBalanceState> emit,
  ) async {
    emit(const TokenBalanceLoading());
    final result = await _getTokenBalance(event.address);
    emit(result.when(ok: TokenBalanceLoaded.new, err: TokenBalanceError.new));
  }
}
