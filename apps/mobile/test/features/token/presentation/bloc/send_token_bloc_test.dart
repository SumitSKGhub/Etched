import 'package:bloc_test/bloc_test.dart';
import 'package:etched/core/chain/transaction_status.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/core/result/result.dart';
import 'package:etched/features/token/domain/entities/eth_balance.dart';
import 'package:etched/features/token/domain/entities/token_amount.dart';
import 'package:etched/features/token/domain/entities/token_balance.dart';
import 'package:etched/features/token/domain/entities/token_info.dart';
import 'package:etched/features/token/domain/entities/transfer_draft.dart';
import 'package:etched/features/token/domain/usecases/prepare_transfer.dart';
import 'package:etched/features/token/domain/usecases/send_token.dart';
import 'package:etched/features/token/domain/usecases/wait_for_token_confirmation.dart';
import 'package:etched/features/token/presentation/bloc/send_token_bloc.dart';
import 'package:etched/features/token/presentation/bloc/send_token_event.dart';
import 'package:etched/features/token/presentation/bloc/send_token_state.dart';
import 'package:etched/features/history/domain/entities/transaction_record.dart';
import 'package:etched/features/history/domain/usecases/record_transaction.dart';
import 'package:etched/features/history/domain/usecases/update_transaction_status.dart';
import 'package:etched/core/security/biometric_gate.dart';
import 'package:etched/core/security/send_guard.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockPrepare extends Mock implements PrepareTransfer {}

class MockSend extends Mock implements SendToken {}

class MockWait extends Mock implements WaitForTokenConfirmation {}

class MockGate extends Mock implements BiometricGate {}

class MockRecordTransaction extends Mock implements RecordTransaction {}

class MockUpdateStatus extends Mock implements UpdateTransactionStatus {}

final fallbackRecord = TransactionRecord(
  owner: '0xfB6916095ca1df60bB79Ce92cE3Ea74c37c5d359',
  hash: '0x1',
  type: TransactionType.tokenTransfer,
  summary: '',
  status: TransactionStatus.pending,
  createdAt: DateTime(2026),
);

final balance = TokenBalance(
  info: const TokenInfo(symbol: 'ETCH', decimals: 18),
  amount: TokenAmount.parse('10', 18)!,
);

final draft = TransferDraft(
  from: '0xfB6916095ca1df60bB79Ce92cE3Ea74c37c5d359',
  recipient: '0x1111111111111111111111111111111111111111',
  amount: TokenAmount.parse('1', 18)!,
  symbol: 'ETCH',
  estimatedFee: EthBalance(BigInt.from(21000)),
);

final review = SendReviewRequested(
  from: '0xfB6916095ca1df60bB79Ce92cE3Ea74c37c5d359',
  recipient: draft.recipient,
  amountText: '1',
  balance: balance,
);

void main() {
  late MockPrepare prepare;
  late MockSend send;
  late MockWait wait;
  late MockRecordTransaction record;
  late MockUpdateStatus updateStatus;
  late MockGate gate;

  setUpAll(() {
    registerFallbackValue(draft);
    registerFallbackValue(balance);
    registerFallbackValue(fallbackRecord);
    registerFallbackValue(TransactionStatus.pending);
  });

  setUp(() {
    prepare = MockPrepare();
    send = MockSend();
    wait = MockWait();
    record = MockRecordTransaction();
    updateStatus = MockUpdateStatus();
    gate = MockGate();
    when(() => gate.authenticate(any()))
        .thenAnswer((_) async => GateResult.approved);
    when(() => record(any())).thenAnswer((_) async => const Ok(null));
    when(() => updateStatus(any(), any()))
        .thenAnswer((_) async => const Ok(null));
  });

  SendTokenBloc build() => SendTokenBloc(
    prepareTransfer: prepare,
    sendToken: send,
    waitForConfirmation: wait,
    recordTransaction: record,
    updateStatus: updateStatus,
    guard: SendGuard(gate: gate, isEnabled: () => true),
    now: () => DateTime(2026, 12, 6),
  );

  void stubPrepareOk() => when(
    () => prepare(
      from: any(named: 'from'),
      recipient: any(named: 'recipient'),
      amountText: any(named: 'amountText'),
      balance: any(named: 'balance'),
    ),
  ).thenAnswer((_) async => Ok(draft));

  group('review', () {
    blocTest<SendTokenBloc, SendTokenState>(
      'valid input: Preparing then Ready with the draft',
      setUp: stubPrepareOk,
      build: build,
      act: (b) => b.add(review),
      expect: () => [const SendPreparing(), SendReady(draft)],
    );

    blocTest<SendTokenBloc, SendTokenState>(
      'invalid input: Preparing then PrepareFailed',
      setUp: () =>
          when(
            () => prepare(
              from: any(named: 'from'),
              recipient: any(named: 'recipient'),
              amountText: any(named: 'amountText'),
              balance: any(named: 'balance'),
            ),
          ).thenAnswer(
            (_) async => const Err(
              ValidationFailure('Amount is more than your balance'),
            ),
          ),
      build: build,
      act: (b) => b.add(review),
      expect: () => [
        const SendPreparing(),
        const SendPrepareFailed(
          ValidationFailure('Amount is more than your balance'),
        ),
      ],
    );
  });

  group('confirm', () {
    blocTest<SendTokenBloc, SendTokenState>(
      'success: AwaitingWallet -> Confirming -> Succeeded',
      setUp: () {
        when(() => send(draft)).thenAnswer((_) async => const Ok('0xh'));
        when(() => wait('0xh'))
            .thenAnswer((_) async => const Ok(TransactionStatus.confirmed));
      },
      build: build,
      seed: () => SendReady(draft),
      act: (b) => b.add(const SendConfirmed()),
      expect: () => [
        SendAwaitingWallet(draft),
        SendConfirming(draft, '0xh'),
        SendSucceeded(draft, '0xh'),
      ],
      verify: (_) {
        final saved =
            verify(() => record(captureAny())).captured.single
                as TransactionRecord;
        expect(saved.hash, '0xh');
        expect(saved.owner, draft.from);
        expect(saved.type, TransactionType.tokenTransfer);
        expect(saved.status, TransactionStatus.pending);
        expect(saved.summary, 'Sent 1 ETCH to 0x1111…1111');
        verify(() => updateStatus('0xh', TransactionStatus.confirmed))
            .called(1);
      },
    );

    blocTest<SendTokenBloc, SendTokenState>(
      'biometric denied: Failed, wallet is never asked, nothing recorded',
      setUp: () =>
          when(() => gate.authenticate(any()))
              .thenAnswer((_) async => GateResult.denied),
      build: build,
      seed: () => SendReady(draft),
      act: (b) => b.add(const SendConfirmed()),
      expect: () => [
        SendFailed(
          draft,
          const AuthFailure('Confirmation cancelled. Nothing was sent.'),
        ),
      ],
      verify: (_) {
        verifyNever(() => send(any()));
        verifyNever(() => record(any()));
      },
    );

    blocTest<SendTokenBloc, SendTokenState>(
      'wallet rejection: Failed without a hash, never waits',
      setUp: () => when(() => send(any())).thenAnswer(
        (_) async => const Err(WalletFailure('Request rejected in wallet')),
      ),
      build: build,
      seed: () => SendReady(draft),
      act: (b) => b.add(const SendConfirmed()),
      expect: () => [
        SendAwaitingWallet(draft),
        SendFailed(draft, const WalletFailure('Request rejected in wallet')),
      ],
      verify: (_) {
        verifyNever(() => wait(any()));
        // rejected in wallet: nothing was sent, nothing to remember
        verifyNever(() => record(any()));
      },
    );

    blocTest<SendTokenBloc, SendTokenState>(
      'reverted on-chain: Failed with ChainFailure and the hash',
      setUp: () {
        when(() => send(any())).thenAnswer((_) async => const Ok('0xh'));
        when(() => wait('0xh'))
            .thenAnswer((_) async => const Ok(TransactionStatus.failed));
      },
      build: build,
      seed: () => SendReady(draft),
      act: (b) => b.add(const SendConfirmed()),
      skip: 2,
      expect: () => [
        SendFailed(
          draft,
          const ChainFailure('Transaction was reverted'),
          transactionHash: '0xh',
        ),
      ],
      verify: (_) =>
          verify(() => updateStatus('0xh', TransactionStatus.failed)).called(1),
    );

    blocTest<SendTokenBloc, SendTokenState>(
      'confirmation timeout: Failed but keeps the hash so it can be looked up',
      setUp: () {
        when(() => send(any())).thenAnswer((_) async => const Ok('0xh'));
        when(() => wait('0xh')).thenAnswer(
          (_) async => const Err(NetworkFailure('Confirmation timed out')),
        );
      },
      build: build,
      seed: () => SendReady(draft),
      act: (b) => b.add(const SendConfirmed()),
      skip: 2,
      expect: () => [
        SendFailed(
          draft,
          const NetworkFailure('Confirmation timed out'),
          transactionHash: '0xh',
        ),
      ],
      // still pending: History re-checks it later
      verify: (_) => verifyNever(() => updateStatus(any(), any())),
    );

    blocTest<SendTokenBloc, SendTokenState>(
      'double tap sends once (droppable)',
      setUp: () {
        when(() => send(any())).thenAnswer((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return const Err(WalletFailure('x'));
        });
      },
      build: build,
      seed: () => SendReady(draft),
      act: (b) => b
        ..add(const SendConfirmed())
        ..add(const SendConfirmed()),
      wait: const Duration(milliseconds: 60),
      verify: (_) => verify(() => send(draft)).called(1),
    );

    blocTest<SendTokenBloc, SendTokenState>(
      'Confirm without a prepared draft does nothing',
      build: build,
      act: (b) => b.add(const SendConfirmed()),
      expect: () => <SendTokenState>[],
      verify: (_) => verifyNever(() => send(any())),
    );
  });

  blocTest<SendTokenBloc, SendTokenState>(
    'Edit returns to the form',
    build: build,
    seed: () => SendReady(draft),
    act: (b) => b.add(const SendEditRequested()),
    expect: () => [const SendInitial()],
  );
}
