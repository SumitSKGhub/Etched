import 'package:equatable/equatable.dart';

sealed class HistoryEvent extends Equatable {
  const HistoryEvent();

  @override
  List<Object?> get props => [];
}

/// Show saved history of [owner], then re-check pending transactions.
/// Used when the screen opens and on pull-to-refresh.
final class HistoryLoadRequested extends HistoryEvent {
  const HistoryLoadRequested(this.owner);

  final String owner;

  @override
  List<Object?> get props => [owner];
}

/// Delete all saved history of [owner].
final class HistoryClearRequested extends HistoryEvent {
  const HistoryClearRequested(this.owner);

  final String owner;

  @override
  List<Object?> get props => [owner];
}
