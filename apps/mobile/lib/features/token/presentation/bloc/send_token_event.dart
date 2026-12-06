import 'package:equatable/equatable.dart';

import '../../domain/entities/token_balance.dart';

sealed class SendTokenEvent extends Equatable {
  const SendTokenEvent();

  @override
  List<Object?> get props => [];
}

/// The user typed a recipient and amount and tapped "Review".
final class SendReviewRequested extends SendTokenEvent {
  const SendReviewRequested({
    required this.from,
    required this.recipient,
    required this.amountText,
    required this.balance,
  });

  final String from;
  final String recipient;
  final String amountText;
  final TokenBalance balance;

  @override
  List<Object?> get props => [from, recipient, amountText, balance];
}

/// The user saw the confirm screen and tapped "Confirm and send".
final class SendConfirmed extends SendTokenEvent {
  const SendConfirmed();
}

/// Back to the form (from the confirm screen or after a failure).
final class SendEditRequested extends SendTokenEvent {
  const SendEditRequested();
}
