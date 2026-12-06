import 'package:dio/dio.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/core/result/result.dart';
import 'package:etched/features/contract_board/data/datasources/board_data_source.dart';
import 'package:etched/features/contract_board/data/repositories/board_repository_impl.dart';
import 'package:etched/features/contract_board/domain/entities/board_message.dart';
import 'package:etched/features/contract_board/domain/entities/transaction_status.dart';
import 'package:etched/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockBoardDataSource extends Mock implements BoardDataSource {}

class MockWalletRepository extends Mock implements WalletRepository {}

BoardMessage msg(int id) => BoardMessage(
  id: id,
  author: '0xabc',
  text: 'm$id',
  timestamp: DateTime.fromMillisecondsSinceEpoch(0),
);

void main() {
  late MockBoardDataSource source;
  late MockWalletRepository wallet;
  late BoardRepositoryImpl repo;

  setUp(() {
    source = MockBoardDataSource();
    wallet = MockWalletRepository();
    when(() => source.contractAddress).thenReturn('0xBOARD');
    repo = BoardRepositoryImpl(
      dataSource: source,
      wallet: wallet,
      pollInterval: const Duration(milliseconds: 1),
      confirmationTimeout: const Duration(milliseconds: 50),
    );
  });

  group('getLatestMessages', () {
    test('empty board returns empty list without fetching', () async {
      when(() => source.getMessageCount()).thenAnswer((_) async => 0);

      final result = await repo.getLatestMessages();

      expect((result as Ok<List<BoardMessage>>).value, isEmpty);
      verifyNever(
        () => source.getMessages(
          offset: any(named: 'offset'),
          limit: any(named: 'limit'),
        ),
      );
    });

    test('asks for the last [limit] and returns newest first', () async {
      when(() => source.getMessageCount()).thenAnswer((_) async => 10);
      when(() => source.getMessages(offset: 7, limit: 3))
          .thenAnswer((_) async => [msg(7), msg(8), msg(9)]);

      final result = await repo.getLatestMessages(limit: 3);

      final ids = (result as Ok<List<BoardMessage>>).value.map((m) => m.id);
      expect(ids, [9, 8, 7]);
    });

    test('fewer messages than limit starts at offset 0', () async {
      when(() => source.getMessageCount()).thenAnswer((_) async => 2);
      when(() => source.getMessages(offset: 0, limit: 2))
          .thenAnswer((_) async => [msg(0), msg(1)]);

      final result = await repo.getLatestMessages(limit: 20);

      expect((result as Ok<List<BoardMessage>>).value.length, 2);
    });

    test('network error becomes NetworkFailure', () async {
      when(() => source.getMessageCount())
          .thenThrow(DioException(requestOptions: RequestOptions()));

      final result = await repo.getLatestMessages();

      expect(
        (result as Err<List<BoardMessage>>).failure,
        isA<NetworkFailure>(),
      );
    });
  });

  group('postMessage', () {
    test(
      'encodes the text and sends it to the contract via the wallet',
      () async {
        when(() => source.encodePostMessage('hi')).thenReturn('0xdata');
        when(() => wallet.sendTransaction(to: '0xBOARD', data: '0xdata'))
            .thenAnswer((_) async => const Ok('0xhash'));

        final result = await repo.postMessage('hi');

        expect((result as Ok<String>).value, '0xhash');
      },
    );

    test('wallet failure is passed through', () async {
      when(() => source.encodePostMessage(any())).thenReturn('0xdata');
      when(
        () => wallet.sendTransaction(
          to: any(named: 'to'),
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => const Err(WalletFailure('Request rejected in wallet')),
      );

      final result = await repo.postMessage('hi');

      expect(
        (result as Err<String>).failure,
        const WalletFailure('Request rejected in wallet'),
      );
    });
  });

  group('waitForConfirmation', () {
    test('polls until the receipt appears', () async {
      var calls = 0;
      when(() => source.getTransactionStatus('0xh')).thenAnswer((_) async {
        calls++;
        return calls < 3 ? null : TransactionStatus.confirmed;
      });

      final result = await repo.waitForConfirmation('0xh');

      expect(
        (result as Ok<TransactionStatus>).value,
        TransactionStatus.confirmed,
      );
      expect(calls, 3);
    });

    test('reverted transaction is reported as failed', () async {
      when(() => source.getTransactionStatus('0xh'))
          .thenAnswer((_) async => TransactionStatus.failed);

      final result = await repo.waitForConfirmation('0xh');

      expect((result as Ok<TransactionStatus>).value, TransactionStatus.failed);
    });

    test('times out when never mined', () async {
      when(() => source.getTransactionStatus('0xh'))
          .thenAnswer((_) async => null);

      final result = await repo.waitForConfirmation('0xh');

      expect(
        (result as Err<TransactionStatus>).failure,
        const NetworkFailure('Confirmation timed out'),
      );
    });

    test('survives a transient poll error', () async {
      var calls = 0;
      when(() => source.getTransactionStatus('0xh')).thenAnswer((_) async {
        calls++;
        if (calls == 1) throw Exception('blip');
        return TransactionStatus.confirmed;
      });

      final result = await repo.waitForConfirmation('0xh');

      expect(result, isA<Ok<TransactionStatus>>());
    });
  });
}
