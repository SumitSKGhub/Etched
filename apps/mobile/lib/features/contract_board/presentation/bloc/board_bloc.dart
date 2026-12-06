import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../../../core/chain/transaction_status.dart';
import '../../domain/usecases/get_latest_messages.dart';
import '../../domain/usecases/post_message.dart';
import '../../domain/usecases/wait_for_confirmation.dart';
import 'board_event.dart';
import 'board_state.dart';

class BoardBloc extends Bloc<BoardEvent, BoardState> {
  BoardBloc({
    required this._getLatestMessages,
    required this._postMessage,
    required this._waitForConfirmation,
  }) : super(const BoardState()) {
    // restartable: a newer refresh cancels an older one still in flight.
    on<BoardRefreshed>(_onRefreshed, transformer: restartable());
    // droppable: a second tap while a post is in flight is ignored, so the
    // same message cannot be sent twice.
    on<BoardMessageSubmitted>(_onSubmitted, transformer: droppable());
    on<BoardPostAcknowledged>(
      (event, emit) => emit(
        state.copyWith(
          postStatus: PostStatus.idle,
          clearPostFailure: true,
          clearTransactionHash: true,
        ),
      ),
    );
  }

  final GetLatestMessages _getLatestMessages;
  final PostMessage _postMessage;
  final WaitForConfirmation _waitForConfirmation;

  Future<void> _onRefreshed(
    BoardRefreshed event,
    Emitter<BoardState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearLoadFailure: true));
    final result = await _getLatestMessages();
    emit(
      result.when(
        ok: (messages) => state.copyWith(messages: messages, isLoading: false),
        err: (failure) =>
            state.copyWith(isLoading: false, loadFailure: failure),
      ),
    );
  }

  Future<void> _onSubmitted(
    BoardMessageSubmitted event,
    Emitter<BoardState> emit,
  ) async {
    emit(
      state.copyWith(
        postStatus: PostStatus.awaitingWallet,
        clearPostFailure: true,
        clearTransactionHash: true,
      ),
    );

    final sent = await _postMessage(event.text);
    final String hash;
    switch (sent) {
      case Ok(:final value):
        hash = value;
      case Err(:final failure):
        emit(
          state.copyWith(postStatus: PostStatus.failed, postFailure: failure),
        );
        return;
    }

    emit(
      state.copyWith(postStatus: PostStatus.confirming, transactionHash: hash),
    );

    final confirmed = await _waitForConfirmation(hash);
    switch (confirmed) {
      case Ok(value: TransactionStatus.confirmed):
        emit(state.copyWith(postStatus: PostStatus.success));
        add(const BoardRefreshed());
      case Ok():
        emit(
          state.copyWith(
            postStatus: PostStatus.failed,
            postFailure: const ChainFailure('Transaction was reverted'),
          ),
        );
      case Err(:final failure):
        emit(
          state.copyWith(postStatus: PostStatus.failed, postFailure: failure),
        );
    }
  }
}
