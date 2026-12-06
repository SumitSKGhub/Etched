import 'package:equatable/equatable.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/transfer_draft.dart';

sealed class SendTokenState extends Equatable {
  const SendTokenState();

  @override
  List<Object?> get props => [];
}

/// The form.
final class SendInitial extends SendTokenState {
  const SendInitial();
}

/// Validating input and estimating the fee.
final class SendPreparing extends SendTokenState {
  const SendPreparing();
}

/// Input was rejected (shown under the form).
final class SendPrepareFailed extends SendTokenState {
  const SendPrepareFailed(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

/// Confirm screen: recipient, amount and fee.
final class SendReady extends SendTokenState {
  const SendReady(this.draft);

  final TransferDraft draft;

  @override
  List<Object?> get props => [draft];
}

/// Waiting for the user to approve in the wallet app.
final class SendAwaitingWallet extends SendTokenState {
  const SendAwaitingWallet(this.draft);

  final TransferDraft draft;

  @override
  List<Object?> get props => [draft];
}

/// Sent; waiting to be mined.
final class SendConfirming extends SendTokenState {
  const SendConfirming(this.draft, this.transactionHash);

  final TransferDraft draft;
  final String transactionHash;

  @override
  List<Object?> get props => [draft, transactionHash];
}

final class SendSucceeded extends SendTokenState {
  const SendSucceeded(this.draft, this.transactionHash);

  final TransferDraft draft;
  final String transactionHash;

  @override
  List<Object?> get props => [draft, transactionHash];
}

/// Rejected in the wallet, reverted, or not confirmed in time. [transactionHash]
/// is set once the transaction was sent, so the user can look it up.
final class SendFailed extends SendTokenState {
  const SendFailed(this.draft, this.failure, {this.transactionHash});

  final TransferDraft draft;
  final Failure failure;
  final String? transactionHash;

  @override
  List<Object?> get props => [draft, failure, transactionHash];
}
