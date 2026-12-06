import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../../../core/security/send_guard.dart';
import '../../../../core/chain/transaction_status.dart';
import '../../../history/domain/entities/transaction_record.dart';
import '../../../history/domain/usecases/record_transaction.dart';
import '../../../history/domain/usecases/update_transaction_status.dart';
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
    required this._recordTransaction,
    required this._updateStatus,
    required this._guard,
    this._now = DateTime.now,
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
  final RecordTransaction _recordTransaction;
  final UpdateTransactionStatus _updateStatus;
  final SendGuard _guard;
  final DateTime Function() _now;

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
    final allowed = await _guard.confirm('Confirm posting your message');
    if (allowed case Err(:final failure)) {
      emit(state.copyWith(postStatus: PostStatus.failed, postFailure: failure));
      return;
    }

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

    // Best effort: a storage problem must not hide a sent transaction.
    await _recordTransaction(
      TransactionRecord(
        owner: event.from,
        hash: hash,
        type: TransactionType.boardPost,
        summary: 'Posted "${_preview(event.text.trim())}"',
        status: TransactionStatus.pending,
        createdAt: _now(),
      ),
    );

    emit(
      state.copyWith(postStatus: PostStatus.confirming, transactionHash: hash),
    );

    final confirmed = await _waitForConfirmation(hash);
    switch (confirmed) {
      case Ok(value: TransactionStatus.confirmed):
        await _updateStatus(hash, TransactionStatus.confirmed);
        emit(state.copyWith(postStatus: PostStatus.success));
        add(const BoardRefreshed());
      case Ok():
        await _updateStatus(hash, TransactionStatus.failed);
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

  static String _preview(String text) =>
      text.length <= 40 ? text : '${text.substring(0, 40)}…';
}
