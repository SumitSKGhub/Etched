import 'package:equatable/equatable.dart';

import '../../../../core/chain/transaction_status.dart';

/// What kind of transaction we sent.
enum TransactionType { tokenTransfer, boardPost }

/// One transaction this app sent, kept on the device so history works
/// offline. The chain is the source of truth for [status]; we cache it.
class TransactionRecord extends Equatable {
  const TransactionRecord({
    required this.owner,
    required this.hash,
    required this.type,
    required this.summary,
    required this.status,
    required this.createdAt,
  });

  /// Wallet address that sent it. History is kept per address.
  final String owner;
  final String hash;
  final TransactionType type;

  /// One line for the list, e.g. `Sent 5 ETCH to 0x5aAe…eaed`.
  final String summary;
  final TransactionStatus status;
  final DateTime createdAt;

  bool get isPending => status == TransactionStatus.pending;

  TransactionRecord copyWith({TransactionStatus? status}) => TransactionRecord(
    owner: owner,
    hash: hash,
    type: type,
    summary: summary,
    status: status ?? this.status,
    createdAt: createdAt,
  );

  @override
  List<Object?> get props => [owner, hash, type, summary, status, createdAt];
}
