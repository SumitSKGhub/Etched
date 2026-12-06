import 'package:bloc_test/bloc_test.dart';
import 'package:etched/core/chain/transaction_status.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/core/result/result.dart';
import 'package:etched/features/history/domain/entities/transaction_record.dart';
import 'package:etched/features/history/domain/usecases/clear_history.dart';
import 'package:etched/features/history/domain/usecases/get_history.dart';
import 'package:etched/features/history/domain/usecases/refresh_pending_transactions.dart';
import 'package:etched/features/history/presentation/bloc/history_bloc.dart';
import 'package:etched/features/history/presentation/bloc/history_event.dart';
import 'package:etched/features/history/presentation/bloc/history_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockGetHistory extends Mock implements GetHistory {}

class MockRefresh extends Mock implements RefreshPendingTransactions {}

class MockClear extends Mock implements ClearHistory {}

const owner = '0xfB6916095ca1df60bB79Ce92cE3Ea74c37c5d359';

TransactionRecord record(TransactionStatus status) => TransactionRecord(
  owner: owner,
  hash: '0xh',
  type: TransactionType.tokenTransfer,
  summary: 'Sent 1 ETCH',
  status: status,
  createdAt: DateTime(2026),
);

void main() {
  late MockGetHistory get;
  late MockRefresh refresh;
  late MockClear clear;

  setUp(() {
    get = MockGetHistory();
    refresh = MockRefresh();
    clear = MockClear();
  });

  HistoryBloc build() => HistoryBloc(
    getHistory: get,
    refreshPending: refresh,
    clearHistory: clear,
  );

  final pending = record(TransactionStatus.pending);
  final confirmed = record(TransactionStatus.confirmed);

  blocTest<HistoryBloc, HistoryState>(
    'shows saved list first, then the re-checked one',
    setUp: () {
      var calls = 0;
      when(() => get(owner))
          .thenAnswer((_) async => Ok(++calls == 1 ? [pending] : [confirmed]));
      when(() => refresh(owner)).thenAnswer((_) async => const Ok(null));
    },
    build: build,
    act: (b) => b.add(const HistoryLoadRequested(owner)),
    expect: () => [
      HistoryState(records: [pending], hasLoaded: true, isRefreshing: true),
      HistoryState(records: [confirmed], hasLoaded: true),
    ],
  );

  blocTest<HistoryBloc, HistoryState>(
    'offline: keeps saved list and reports the failure',
    setUp: () {
      when(() => get(owner)).thenAnswer((_) async => Ok([pending]));
      when(() => refresh(owner)).thenAnswer(
        (_) async => const Err(NetworkFailure('Could not reach the network')),
      );
    },
    build: build,
    act: (b) => b.add(const HistoryLoadRequested(owner)),
    expect: () => [
      HistoryState(records: [pending], hasLoaded: true, isRefreshing: true),
      HistoryState(
        records: [pending],
        hasLoaded: true,
        failure: const NetworkFailure('Could not reach the network'),
      ),
    ],
  );

  blocTest<HistoryBloc, HistoryState>(
    'storage failure while reading: loaded, empty, failure shown',
    setUp: () {
      when(() => get(owner)).thenAnswer(
        (_) async => const Err(StorageFailure('Could not read saved history')),
      );
      when(() => refresh(owner)).thenAnswer((_) async => const Ok(null));
    },
    build: build,
    act: (b) => b.add(const HistoryLoadRequested(owner)),
    verify: (b) {
      expect(b.state.hasLoaded, isTrue);
      expect(b.state.records, isEmpty);
      expect(b.state.failure, isA<StorageFailure>());
      expect(b.state.isRefreshing, isFalse);
    },
  );

  blocTest<HistoryBloc, HistoryState>(
    'clear: empties the list',
    setUp: () =>
        when(() => clear(owner)).thenAnswer((_) async => const Ok(null)),
    build: build,
    seed: () => HistoryState(records: [pending], hasLoaded: true),
    act: (b) => b.add(const HistoryClearRequested(owner)),
    expect: () => [const HistoryState(hasLoaded: true)],
  );

  blocTest<HistoryBloc, HistoryState>(
    'clear failure: keeps the list and reports it',
    setUp: () => when(() => clear(owner)).thenAnswer(
      (_) async => const Err(StorageFailure('Could not clear history')),
    ),
    build: build,
    seed: () => HistoryState(records: [pending], hasLoaded: true),
    act: (b) => b.add(const HistoryClearRequested(owner)),
    expect: () => [
      HistoryState(
        records: [pending],
        hasLoaded: true,
        failure: const StorageFailure('Could not clear history'),
      ),
    ],
  );
}
