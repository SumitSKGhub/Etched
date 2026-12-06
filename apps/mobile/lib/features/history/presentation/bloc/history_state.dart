import 'package:equatable/equatable.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/transaction_record.dart';

class HistoryState extends Equatable {
  const HistoryState({
    this.records = const [],
    this.hasLoaded = false,
    this.isRefreshing = false,
    this.failure,
  });

  /// Newest first.
  final List<TransactionRecord> records;

  /// True once the saved list was read (even if it is empty).
  final bool hasLoaded;

  /// True while pending transactions are being re-checked on the chain.
  final bool isRefreshing;

  /// Latest problem: could not read storage, or the re-check failed (e.g.
  /// offline). The saved [records] are still shown.
  final Failure? failure;

  HistoryState copyWith({
    List<TransactionRecord>? records,
    bool? hasLoaded,
    bool? isRefreshing,
    Failure? failure,
    bool clearFailure = false,
  }) => HistoryState(
    records: records ?? this.records,
    hasLoaded: hasLoaded ?? this.hasLoaded,
    isRefreshing: isRefreshing ?? this.isRefreshing,
    failure: clearFailure ? null : failure ?? this.failure,
  );

  @override
  List<Object?> get props => [records, hasLoaded, isRefreshing, failure];
}
