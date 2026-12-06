import 'package:dio/dio.dart';
import 'package:etched/core/chain/transaction_status.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/core/result/result.dart';
import 'package:etched/features/history/data/datasources/history_local_data_source.dart';
import 'package:etched/features/history/data/datasources/receipt_data_source.dart';
import 'package:etched/features/history/data/repositories/history_repository_impl.dart';
import 'package:etched/features/history/domain/entities/transaction_record.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockLocal extends Mock implements HistoryLocalDataSource {}

class MockReceipts extends Mock implements ReceiptDataSource {}

const me = '0xfB6916095ca1df60bB79Ce92cE3Ea74c37c5d359';

TransactionRecord rec(
  String hash,
  int at, {
  TransactionStatus status = TransactionStatus.pending,
}) => TransactionRecord(
  owner: me,
  hash: hash,
  type: TransactionType.boardPost,
  summary: 'Posted a message',
  status: status,
  createdAt: DateTime.fromMillisecondsSinceEpoch(at),
);

void main() {
  late MockLocal local;
  late MockReceipts receipts;
  late HistoryRepositoryImpl repo;

  setUpAll(() {
    registerFallbackValue(rec('0x', 0));
    registerFallbackValue(TransactionStatus.pending);
  });

  setUp(() {
    local = MockLocal();
    receipts = MockReceipts();
    repo = HistoryRepositoryImpl(local: local, receipts: receipts);
    when(() => local.updateStatus(any(), any())).thenAnswer((_) async {});
  });

  test('list returns newest first', () async {
    when(() => local.recordsOf(me)).thenAnswer(
      (_) async => [rec('0xold', 1), rec('0xnew', 3), rec('0xmid', 2)],
    );

    final result = await repo.list(me);

    expect((result as Ok<List<TransactionRecord>>).value.map((r) => r.hash), [
      '0xnew',
      '0xmid',
      '0xold',
    ]);
  });

  test('a storage error becomes StorageFailure', () async {
    when(() => local.recordsOf(any())).thenThrow(Exception('disk'));

    final result = await repo.list(me);

    expect(
      (result as Err<List<TransactionRecord>>).failure,
      isA<StorageFailure>(),
    );
  });

  test('add stores the record', () async {
    when(() => local.put(any())).thenAnswer((_) async {});

    final result = await repo.add(rec('0xa', 1));

    expect(result, isA<Ok<void>>());
    verify(() => local.put(rec('0xa', 1))).called(1);
  });

  group('refreshPending', () {
    test('updates only the pending records that were mined', () async {
      when(() => local.recordsOf(me)).thenAnswer(
        (_) async => [
          rec('0xmined', 1),
          rec('0xwaiting', 2),
          rec('0xdone', 3, status: TransactionStatus.confirmed),
        ],
      );
      when(() => receipts.getStatus('0xmined'))
          .thenAnswer((_) async => TransactionStatus.confirmed);
      when(() => receipts.getStatus('0xwaiting')).thenAnswer((_) async => null);

      final result = await repo.refreshPending(me);

      expect(result, isA<Ok<void>>());
      verify(() => local.updateStatus('0xmined', TransactionStatus.confirmed))
          .called(1);
      verifyNever(() => local.updateStatus('0xwaiting', any()));
      // already confirmed: the chain is not asked again
      verifyNever(() => receipts.getStatus('0xdone'));
    });

    test('a reverted transaction is stored as failed', () async {
      when(() => local.recordsOf(me)).thenAnswer((_) async => [rec('0xr', 1)]);
      when(() => receipts.getStatus('0xr'))
          .thenAnswer((_) async => TransactionStatus.failed);

      await repo.refreshPending(me);

      verify(() => local.updateStatus('0xr', TransactionStatus.failed))
          .called(1);
    });

    test('offline: records untouched, NetworkFailure returned', () async {
      when(() => local.recordsOf(me)).thenAnswer((_) async => [rec('0xa', 1)]);
      when(() => receipts.getStatus(any()))
          .thenThrow(DioException(requestOptions: RequestOptions()));

      final result = await repo.refreshPending(me);

      expect((result as Err<void>).failure, isA<NetworkFailure>());
      verifyNever(() => local.updateStatus(any(), any()));
    });

    test('one failing check does not stop the others', () async {
      when(() => local.recordsOf(me))
          .thenAnswer((_) async => [rec('0xbad', 1), rec('0xgood', 2)]);
      when(() => receipts.getStatus('0xbad')).thenThrow(Exception('rpc'));
      when(() => receipts.getStatus('0xgood'))
          .thenAnswer((_) async => TransactionStatus.confirmed);

      final result = await repo.refreshPending(me);

      expect(result, isA<Err<void>>());
      verify(() => local.updateStatus('0xgood', TransactionStatus.confirmed))
          .called(1);
    });
  });

  test('clear deletes that address only', () async {
    when(() => local.deleteAllOf(me)).thenAnswer((_) async {});

    expect(await repo.clear(me), isA<Ok<void>>());
    verify(() => local.deleteAllOf(me)).called(1);
  });
}
