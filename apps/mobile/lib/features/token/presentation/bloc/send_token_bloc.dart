import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/chain/transaction_status.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/usecases/prepare_transfer.dart';
import '../../domain/usecases/send_token.dart';
import '../../domain/usecases/wait_for_token_confirmation.dart';
import 'send_token_event.dart';
import 'send_token_state.dart';

class SendTokenBloc extends Bloc<SendTokenEvent, SendTokenState> {
  SendTokenBloc({
    required this._prepareTransfer,
    required this._sendToken,
    required this._waitForConfirmation,
  }) : super(const SendInitial()) {
    // restartable: tapping Review again replaces a review still in flight.
    on<SendReviewRequested>(_onReview, transformer: restartable());
    // droppable: a second tap on "Confirm and send" is ignored, so the same
    // transfer can never be sent twice.
    on<SendConfirmed>(_onConfirmed, transformer: droppable());
    on<SendEditRequested>((event, emit) => emit(const SendInitial()));
  }

  final PrepareTransfer _prepareTransfer;
  final SendToken _sendToken;
  final WaitForTokenConfirmation _waitForConfirmation;

  Future<void> _onReview(
    SendReviewRequested event,
    Emitter<SendTokenState> emit,
  ) async {
    emit(const SendPreparing());
    final result = await _prepareTransfer(
      from: event.from,
      recipient: event.recipient,
      amountText: event.amountText,
      balance: event.balance,
    );
    emit(result.when(ok: SendReady.new, err: SendPrepareFailed.new));
  }

  Future<void> _onConfirmed(
    SendConfirmed event,
    Emitter<SendTokenState> emit,
  ) async {
    final current = state;
    if (current is! SendReady) return; // only from the confirm screen
    final draft = current.draft;

    emit(SendAwaitingWallet(draft));
    final sent = await _sendToken(draft);
    final String hash;
    switch (sent) {
      case Ok(:final value):
        hash = value;
      case Err(:final failure):
        emit(SendFailed(draft, failure));
        return;
    }

    emit(SendConfirming(draft, hash));
    final confirmed = await _waitForConfirmation(hash);
    switch (confirmed) {
      case Ok(value: TransactionStatus.confirmed):
        emit(SendSucceeded(draft, hash));
      case Ok():
        emit(
          SendFailed(
            draft,
            const ChainFailure('Transaction was reverted'),
            transactionHash: hash,
          ),
        );
      case Err(:final failure):
        emit(SendFailed(draft, failure, transactionHash: hash));
    }
  }
}
