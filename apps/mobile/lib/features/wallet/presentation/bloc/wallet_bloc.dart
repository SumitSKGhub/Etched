import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../domain/entities/wallet_session.dart';
import '../../domain/usecases/connect_wallet.dart';
import '../../domain/usecases/disconnect_wallet.dart';
import '../../domain/usecases/restore_wallet_session.dart';
import '../../domain/usecases/watch_wallet_session.dart';
import 'wallet_event.dart';
import 'wallet_state.dart';

class WalletBloc extends Bloc<WalletEvent, WalletState> {
  WalletBloc({
    required this._connectWallet,
    required this._disconnectWallet,
    required this._restoreWalletSession,
    required this._watchWalletSession,
    required this._expectedChainId,
  }) : super(const WalletInitial()) {
    on<WalletStarted>(_onStarted);
    // droppable: a second tap while a connect is running is ignored.
    on<WalletConnectRequested>(_onConnectRequested, transformer: droppable());
    on<WalletDisconnectRequested>(_onDisconnectRequested);
    on<WalletSessionChanged>(_onSessionChanged);
  }

  final ConnectWallet _connectWallet;
  final DisconnectWallet _disconnectWallet;
  final RestoreWalletSession _restoreWalletSession;
  final WatchWalletSession _watchWalletSession;
  final int _expectedChainId;

  StreamSubscription<WalletSession?>? _subscription;

  WalletState _stateFor(WalletSession? session) {
    if (session == null) return const WalletDisconnected();
    return session.chainId == _expectedChainId
        ? WalletConnected(session)
        : WalletWrongNetwork(session);
  }

  Future<void> _onStarted(
    WalletStarted event,
    Emitter<WalletState> emit,
  ) async {
    await _subscription?.cancel();
    _subscription = _watchWalletSession().listen(
      (session) => add(WalletSessionChanged(session)),
    );

    final result = await _restoreWalletSession();
    emit(result.when(ok: _stateFor, err: WalletError.new));
  }

  Future<void> _onConnectRequested(
    WalletConnectRequested event,
    Emitter<WalletState> emit,
  ) async {
    emit(const WalletConnecting());
    final result = await _connectWallet();
    emit(result.when(ok: _stateFor, err: WalletError.new));
  }

  Future<void> _onDisconnectRequested(
    WalletDisconnectRequested event,
    Emitter<WalletState> emit,
  ) async {
    final result = await _disconnectWallet();
    emit(switch (result) {
      Ok() => const WalletDisconnected(),
      Err(:final failure) => WalletError(failure),
    });
  }

  void _onSessionChanged(
    WalletSessionChanged event,
    Emitter<WalletState> emit,
  ) {
    emit(_stateFor(event.session));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
