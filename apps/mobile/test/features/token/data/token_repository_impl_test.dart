import 'package:dio/dio.dart';
import 'package:etched/core/chain/confirmation_poller.dart';
import 'package:etched/core/chain/transaction_status.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/core/result/result.dart';
import 'package:etched/features/token/data/datasources/token_data_source.dart';
import 'package:etched/features/token/data/repositories/token_repository_impl.dart';
import 'package:etched/features/token/domain/entities/eth_balance.dart';
import 'package:etched/features/token/domain/entities/token_amount.dart';
import 'package:etched/features/token/domain/entities/token_balance.dart';
import 'package:etched/features/token/domain/entities/token_info.dart';
import 'package:etched/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:web3dart/json_rpc.dart';

class MockSource extends Mock implements TokenDataSource {}

class MockWallet extends Mock implements WalletRepository {}

const me = '0xfB6916095ca1df60bB79Ce92cE3Ea74c37c5d359';
// Valid EIP-55 address (from the EIP-55 spec examples).
const checksummed = '0x5aAeb6053F3E94C9b9A09f33669435E7Ef1BeAed';
const info = TokenInfo(symbol: 'ETCH', decimals: 18);

void main() {
  late MockSource source;
  late MockWallet wallet;
  late TokenRepositoryImpl repo;
  final amount = TokenAmount.parse('1', 18)!;

  setUpAll(() => registerFallbackValue(BigInt.zero));

  setUp(() {
    source = MockSource();
    wallet = MockWallet();
    when(() => source.contractAddress).thenReturn('0xTOKEN');
    repo = TokenRepositoryImpl(
      dataSource: source,
      wallet: wallet,
      poller: const ConfirmationPoller(
        pollInterval: Duration(milliseconds: 1),
        timeout: Duration(milliseconds: 30),
      ),
    );
  });

  group('getBalance', () {
    test('combines token info and balance', () async {
      when(() => source.getInfo()).thenAnswer((_) async => info);
      when(() => source.balanceOf(me))
          .thenAnswer((_) async => BigInt.from(10).pow(18) * BigInt.two);

      final result = await repo.getBalance(me);

      expect(
        (result as Ok<TokenBalance>).value,
        TokenBalance(info: info, amount: TokenAmount.parse('2', 18)!),
      );
    });

    test('reads symbol and decimals only once', () async {
      when(() => source.getInfo()).thenAnswer((_) async => info);
      when(() => source.balanceOf(any())).thenAnswer((_) async => BigInt.zero);

      await repo.getBalance(me);
      await repo.getBalance(me);

      verify(() => source.getInfo()).called(1);
    });

    test('network error becomes NetworkFailure', () async {
      when(() => source.getInfo())
          .thenThrow(DioException(requestOptions: RequestOptions()));

      final result = await repo.getBalance(me);

      expect((result as Err<TokenBalance>).failure, isA<NetworkFailure>());
    });
  });

  group('estimateTransferFee', () {
    test('returns gas * price as ETH', () async {
      when(
        () => source.estimateTransferFeeWei(
          from: me,
          to: checksummed,
          amount: amount.raw,
        ),
      ).thenAnswer((_) async => BigInt.from(1234));

      final result = await repo.estimateTransferFee(
        from: me,
        recipient: checksummed,
        amount: amount,
      );

      expect((result as Ok<EthBalance>).value, EthBalance(BigInt.from(1234)));
    });

    test('mixed-case address with a wrong checksum is rejected', () async {
      // Same address with one letter's case flipped.
      final typo = checksummed.replaceFirst('aAeb', 'AAeb');

      final result = await repo.estimateTransferFee(
        from: me,
        recipient: typo,
        amount: amount,
      );

      expect((result as Err<EthBalance>).failure, isA<ValidationFailure>());
      verifyNever(
        () => source.estimateTransferFeeWei(
          from: any(named: 'from'),
          to: any(named: 'to'),
          amount: any(named: 'amount'),
        ),
      );
    });

    test('all-lowercase address (no checksum) is accepted', () async {
      when(
        () => source.estimateTransferFeeWei(
          from: any(named: 'from'),
          to: checksummed,
          amount: any(named: 'amount'),
        ),
      ).thenAnswer((_) async => BigInt.one);

      final result = await repo.estimateTransferFee(
        from: me,
        recipient: checksummed.toLowerCase(),
        amount: amount,
      );

      expect(result, isA<Ok<EthBalance>>());
    });

    test('a reverting estimate becomes a clear ChainFailure', () async {
      when(
        () => source.estimateTransferFeeWei(
          from: any(named: 'from'),
          to: any(named: 'to'),
          amount: any(named: 'amount'),
        ),
      ).thenThrow(RPCError(3, 'execution reverted', null));

      final result = await repo.estimateTransferFee(
        from: me,
        recipient: checksummed,
        amount: amount,
      );

      final failure = (result as Err<EthBalance>).failure;
      expect(failure, isA<ChainFailure>());
      expect(failure.message, contains('would fail'));
    });
  });

  group('sendToken', () {
    test('encodes the transfer and sends it to the token contract', () async {
      when(() => source.encodeTransfer(to: checksummed, amount: amount.raw))
          .thenReturn('0xdata');
      when(() => wallet.sendTransaction(to: '0xTOKEN', data: '0xdata'))
          .thenAnswer((_) async => const Ok('0xhash'));

      final result = await repo.sendToken(
        recipient: checksummed,
        amount: amount,
      );

      expect((result as Ok<String>).value, '0xhash');
    });

    test('bad checksum: nothing is sent to the wallet', () async {
      final typo = checksummed.replaceFirst('aAeb', 'AAeb');

      final result = await repo.sendToken(recipient: typo, amount: amount);

      expect((result as Err<String>).failure, isA<ValidationFailure>());
      verifyNever(
        () => wallet.sendTransaction(
          to: any(named: 'to'),
          data: any(named: 'data'),
        ),
      );
    });

    test('wallet rejection is passed through', () async {
      when(
        () => source.encodeTransfer(
          to: any(named: 'to'),
          amount: any(named: 'amount'),
        ),
      ).thenReturn('0xdata');
      when(
        () => wallet.sendTransaction(
          to: any(named: 'to'),
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => const Err(WalletFailure('Request rejected in wallet')),
      );

      final result = await repo.sendToken(
        recipient: checksummed,
        amount: amount,
      );

      expect(
        (result as Err<String>).failure,
        const WalletFailure('Request rejected in wallet'),
      );
    });
  });

  test('waitForConfirmation reports the receipt outcome', () async {
    when(() => source.getTransactionStatus('0xh'))
        .thenAnswer((_) async => TransactionStatus.confirmed);

    final result = await repo.waitForConfirmation('0xh');

    expect(
      (result as Ok<TransactionStatus>).value,
      TransactionStatus.confirmed,
    );
  });
}
