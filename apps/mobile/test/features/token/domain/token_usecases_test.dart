import 'package:etched/core/error/failure.dart';
import 'package:etched/core/result/result.dart';
import 'package:etched/features/token/domain/entities/eth_balance.dart';
import 'package:etched/features/token/domain/entities/token_amount.dart';
import 'package:etched/features/token/domain/entities/token_balance.dart';
import 'package:etched/features/token/domain/entities/token_info.dart';
import 'package:etched/features/token/domain/entities/transfer_draft.dart';
import 'package:etched/features/token/domain/repositories/token_repository.dart';
import 'package:etched/features/token/domain/usecases/get_token_balance.dart';
import 'package:etched/features/token/domain/usecases/prepare_transfer.dart';
import 'package:etched/features/token/domain/usecases/send_token.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockTokenRepository extends Mock implements TokenRepository {}

const me = '0xfB6916095ca1df60bB79Ce92cE3Ea74c37c5d359';
const other = '0x1111111111111111111111111111111111111111';
const info = TokenInfo(symbol: 'ETCH', decimals: 18);

TokenBalance balanceOf(String tokens) =>
    TokenBalance(info: info, amount: TokenAmount.parse(tokens, 18)!);

void main() {
  late MockTokenRepository repo;

  setUpAll(() {
    registerFallbackValue(TokenAmount(BigInt.one, 18));
  });
  setUp(() => repo = MockTokenRepository());

  group('GetTokenBalance', () {
    test(
      'rejects a malformed address without calling the repository',
      () async {
        final result = await GetTokenBalance(repo)('0x123');

        expect((result as Err<TokenBalance>).failure, isA<ValidationFailure>());
        verifyNever(() => repo.getBalance(any()));
      },
    );

    test('passes a valid address through', () async {
      when(() => repo.getBalance(me))
          .thenAnswer((_) async => Ok(balanceOf('5')));

      final result = await GetTokenBalance(repo)(me);

      expect((result as Ok<TokenBalance>).value, balanceOf('5'));
    });
  });

  group('PrepareTransfer', () {
    late PrepareTransfer prepare;

    setUp(() {
      prepare = PrepareTransfer(repo);
      when(
        () => repo.estimateTransferFee(
          from: any(named: 'from'),
          recipient: any(named: 'recipient'),
          amount: any(named: 'amount'),
        ),
      ).thenAnswer((_) async => Ok(EthBalance(BigInt.from(21000))));
    });

    Future<Result<TransferDraft>> run({
      String recipient = other,
      String amount = '1',
      String balance = '10',
    }) => prepare(
      from: me,
      recipient: recipient,
      amountText: amount,
      balance: balanceOf(balance),
    );

    String? errorOf(Result<TransferDraft> r) =>
        r is Err<TransferDraft> ? r.failure.message : null;

    test('valid input returns a draft with the estimated fee', () async {
      final result = await run(amount: '1.5');

      final draft = (result as Ok<TransferDraft>).value;
      expect(draft.recipient, other);
      expect(draft.amount, TokenAmount.parse('1.5', 18));
      expect(draft.symbol, 'ETCH');
      expect(draft.estimatedFee, EthBalance(BigInt.from(21000)));
    });

    test('recipient is trimmed', () async {
      final result = await run(recipient: '  $other  ');

      expect((result as Ok<TransferDraft>).value.recipient, other);
    });

    for (final bad in [
      '',
      '0x123',
      'hello',
      '1111111111111111111111111111111111111111',
    ]) {
      test('rejects malformed recipient "$bad"', () async {
        expect(errorOf(await run(recipient: bad)), 'Enter a valid 0x address');
      });
    }

    test('rejects the zero address', () async {
      final r = await run(recipient: '0x${'0' * 40}');
      expect(errorOf(r), 'Cannot send to the zero address');
    });

    test('rejects sending to yourself (any casing)', () async {
      expect(errorOf(await run(recipient: me)), 'Cannot send to yourself');
      expect(
        errorOf(await run(recipient: me.toLowerCase())),
        'Cannot send to yourself',
      );
    });

    test('rejects unparsable amounts', () async {
      for (final bad in ['', 'abc', '-1', '1e3', '0.0000000000000000001']) {
        expect(errorOf(await run(amount: bad)), isNotNull, reason: bad);
      }
    });

    test('rejects zero', () async {
      expect(
        errorOf(await run(amount: '0')),
        'Amount must be greater than zero',
      );
    });

    test('rejects more than the balance', () async {
      expect(
        errorOf(await run(amount: '10.000000000000000001')),
        'Amount is more than your balance',
      );
    });

    test('exactly the whole balance is allowed', () async {
      expect(await run(amount: '10'), isA<Ok<TransferDraft>>());
    });

    test('no fee estimate is requested for invalid input', () async {
      await run(amount: '0');

      verifyNever(
        () => repo.estimateTransferFee(
          from: any(named: 'from'),
          recipient: any(named: 'recipient'),
          amount: any(named: 'amount'),
        ),
      );
    });

    test('a failing estimate is passed through', () async {
      when(
        () => repo.estimateTransferFee(
          from: any(named: 'from'),
          recipient: any(named: 'recipient'),
          amount: any(named: 'amount'),
        ),
      ).thenAnswer((_) async => const Err(ChainFailure('would fail')));

      expect(errorOf(await run()), 'would fail');
    });
  });

  test('SendToken sends exactly the draft the user confirmed', () async {
    final draft = TransferDraft(
      from: '0xfB6916095ca1df60bB79Ce92cE3Ea74c37c5d359',
      recipient: other,
      amount: TokenAmount.parse('2', 18)!,
      symbol: 'ETCH',
      estimatedFee: EthBalance(BigInt.one),
    );
    when(() => repo.sendToken(recipient: other, amount: draft.amount))
        .thenAnswer((_) async => const Ok('0xhash'));

    final result = await SendToken(repo)(draft);

    expect((result as Ok<String>).value, '0xhash');
  });
}
