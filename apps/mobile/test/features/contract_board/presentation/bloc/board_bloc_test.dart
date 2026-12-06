import 'package:bloc_test/bloc_test.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/core/result/result.dart';
import 'package:etched/features/contract_board/domain/entities/board_message.dart';
import 'package:etched/core/chain/transaction_status.dart';
import 'package:etched/features/contract_board/domain/usecases/get_latest_messages.dart';
import 'package:etched/features/contract_board/domain/usecases/post_message.dart';
import 'package:etched/features/contract_board/domain/usecases/wait_for_confirmation.dart';
import 'package:etched/features/contract_board/presentation/bloc/board_bloc.dart';
import 'package:etched/features/contract_board/presentation/bloc/board_event.dart';
import 'package:etched/features/contract_board/presentation/bloc/board_state.dart';
import 'package:etched/features/history/domain/entities/transaction_record.dart';
import 'package:etched/features/history/domain/usecases/record_transaction.dart';
import 'package:etched/features/history/domain/usecases/update_transaction_status.dart';
import 'package:etched/core/security/biometric_gate.dart';
import 'package:etched/core/security/send_guard.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockGetLatestMessages extends Mock implements GetLatestMessages {}

class MockPostMessage extends Mock implements PostMessage {}

class MockWaitForConfirmation extends Mock implements WaitForConfirmation {}

const owner = '0xfB6916095ca1df60bB79Ce92cE3Ea74c37c5d359';

class MockGate extends Mock implements BiometricGate {}

class MockRecordTransaction extends Mock implements RecordTransaction {}

class MockUpdateStatus extends Mock implements UpdateTransactionStatus {}

final fallbackRecord = TransactionRecord(
  owner: owner,
  hash: '0x1',
  type: TransactionType.boardPost,
  summary: '',
  status: TransactionStatus.pending,
  createdAt: DateTime(2026),
);

final message = BoardMessage(
  id: 0,
  author: '0xabc',
  text: 'hi',
  timestamp: DateTime.fromMillisecondsSinceEpoch(0),
);

void main() {
  late MockGetLatestMessages getLatest;
  late MockPostMessage post;
  late MockWaitForConfirmation wait;
  late MockRecordTransaction record;
  late MockUpdateStatus updateStatus;
  late MockGate gate;

  setUpAll(() {
    registerFallbackValue(fallbackRecord);
    registerFallbackValue(TransactionStatus.pending);
  });

  setUp(() {
    getLatest = MockGetLatestMessages();
    post = MockPostMessage();
    wait = MockWaitForConfirmation();
    record = MockRecordTransaction();
    updateStatus = MockUpdateStatus();
    gate = MockGate();
    when(() => gate.authenticate(any()))
        .thenAnswer((_) async => GateResult.approved);
    when(() => record(any())).thenAnswer((_) async => const Ok(null));
    when(() => updateStatus(any(), any()))
        .thenAnswer((_) async => const Ok(null));
  });

  BoardBloc build() => BoardBloc(
    getLatestMessages: getLatest,
    postMessage: post,
    waitForConfirmation: wait,
    recordTransaction: record,
    updateStatus: updateStatus,
    guard: SendGuard(gate: gate, isEnabled: () => true),
    now: () => DateTime(2026, 12, 6),
  );

  group('BoardRefreshed', () {
    blocTest<BoardBloc, BoardState>(
      'loads messages',
      setUp: () =>
          when(() => getLatest()).thenAnswer((_) async => Ok([message])),
      build: build,
      act: (b) => b.add(const BoardRefreshed()),
      expect: () => [
        const BoardState(isLoading: true),
        BoardState(messages: [message]),
      ],
    );

    blocTest<BoardBloc, BoardState>(
      'keeps old messages and reports failure on error',
      setUp: () =>
          when(() => getLatest())
              .thenAnswer((_) async => const Err(NetworkFailure('offline'))),
      build: build,
      seed: () => BoardState(messages: [message]),
      act: (b) => b.add(const BoardRefreshed()),
      expect: () => [
        BoardState(messages: [message], isLoading: true),
        BoardState(
          messages: [message],
          loadFailure: const NetworkFailure('offline'),
        ),
      ],
    );
  });

  group('BoardMessageSubmitted', () {
    blocTest<BoardBloc, BoardState>(
      'success: awaiting wallet -> confirming -> success, then refreshes',
      setUp: () {
        when(() => post('hi')).thenAnswer((_) async => const Ok('0xh'));
        when(() => wait('0xh'))
            .thenAnswer((_) async => const Ok(TransactionStatus.confirmed));
        when(() => getLatest()).thenAnswer((_) async => Ok([message]));
      },
      build: build,
      act: (b) => b.add(const BoardMessageSubmitted('hi', from: owner)),
      expect: () => [
        const BoardState(postStatus: PostStatus.awaitingWallet),
        const BoardState(
          postStatus: PostStatus.confirming,
          transactionHash: '0xh',
        ),
        const BoardState(
          postStatus: PostStatus.success,
          transactionHash: '0xh',
        ),
        const BoardState(
          postStatus: PostStatus.success,
          transactionHash: '0xh',
          isLoading: true,
        ),
        BoardState(
          postStatus: PostStatus.success,
          transactionHash: '0xh',
          messages: [message],
        ),
      ],
      verify: (_) {
        verify(() => wait('0xh')).called(1);
        // saved as pending first, then marked confirmed
        final saved =
            verify(() => record(captureAny())).captured.single
                as TransactionRecord;
        expect(saved.hash, '0xh');
        expect(saved.owner, owner);
        expect(saved.type, TransactionType.boardPost);
        expect(saved.status, TransactionStatus.pending);
        expect(saved.summary, 'Posted "hi"');
        verify(() => updateStatus('0xh', TransactionStatus.confirmed))
            .called(1);
      },
    );

    blocTest<BoardBloc, BoardState>(
      'a history storage failure does not stop the post flow',
      setUp: () {
        when(() => post('hi')).thenAnswer((_) async => const Ok('0xh'));
        when(() => record(any()))
            .thenAnswer((_) async => const Err(StorageFailure('disk full')));
        when(() => wait('0xh'))
            .thenAnswer((_) async => const Ok(TransactionStatus.confirmed));
        when(() => getLatest()).thenAnswer((_) async => Ok([message]));
      },
      build: build,
      act: (b) => b.add(const BoardMessageSubmitted('hi', from: owner)),
      verify: (b) => expect(b.state.messages, [message]),
    );

    blocTest<BoardBloc, BoardState>(
      'biometric denied: failed, wallet is never asked',
      setUp: () =>
          when(() => gate.authenticate(any()))
              .thenAnswer((_) async => GateResult.denied),
      build: build,
      act: (b) => b.add(const BoardMessageSubmitted('hi', from: owner)),
      expect: () => [
        const BoardState(
          postStatus: PostStatus.failed,
          postFailure: AuthFailure('Confirmation cancelled. Nothing was sent.'),
        ),
      ],
      verify: (_) => verifyNever(() => post(any())),
    );

    blocTest<BoardBloc, BoardState>(
      'wallet rejection: failed, never waits for confirmation',
      setUp: () => when(() => post(any())).thenAnswer(
        (_) async => const Err(WalletFailure('Request rejected in wallet')),
      ),
      build: build,
      act: (b) => b.add(const BoardMessageSubmitted('hi', from: owner)),
      expect: () => [
        const BoardState(postStatus: PostStatus.awaitingWallet),
        const BoardState(
          postStatus: PostStatus.failed,
          postFailure: WalletFailure('Request rejected in wallet'),
        ),
      ],
      verify: (_) => verifyNever(() => wait(any())),
    );

    blocTest<BoardBloc, BoardState>(
      'reverted transaction: failed with ChainFailure, no refresh',
      setUp: () {
        when(() => post(any())).thenAnswer((_) async => const Ok('0xh'));
        when(() => wait('0xh'))
            .thenAnswer((_) async => const Ok(TransactionStatus.failed));
      },
      build: build,
      act: (b) => b.add(const BoardMessageSubmitted('hi', from: owner)),
      expect: () => [
        const BoardState(postStatus: PostStatus.awaitingWallet),
        const BoardState(
          postStatus: PostStatus.confirming,
          transactionHash: '0xh',
        ),
        const BoardState(
          postStatus: PostStatus.failed,
          transactionHash: '0xh',
          postFailure: ChainFailure('Transaction was reverted'),
        ),
      ],
      verify: (_) => verifyNever(() => getLatest()),
    );

    blocTest<BoardBloc, BoardState>(
      'confirmation error is reported as failed',
      setUp: () {
        when(() => post(any())).thenAnswer((_) async => const Ok('0xh'));
        when(() => wait('0xh')).thenAnswer(
          (_) async => const Err(NetworkFailure('Confirmation timed out')),
        );
      },
      build: build,
      act: (b) => b.add(const BoardMessageSubmitted('hi', from: owner)),
      skip: 2,
      expect: () => [
        const BoardState(
          postStatus: PostStatus.failed,
          transactionHash: '0xh',
          postFailure: NetworkFailure('Confirmation timed out'),
        ),
      ],
    );

    blocTest<BoardBloc, BoardState>(
      'double tap while posting sends only once (droppable)',
      setUp: () {
        when(() => post(any())).thenAnswer((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return const Err(WalletFailure('x'));
        });
      },
      build: build,
      act: (b) {
        b
          ..add(const BoardMessageSubmitted('hi', from: owner))
          ..add(const BoardMessageSubmitted('hi', from: owner));
      },
      wait: const Duration(milliseconds: 60),
      verify: (_) => verify(() => post('hi')).called(1),
    );
  });

  blocTest<BoardBloc, BoardState>(
    'BoardPostAcknowledged returns to idle and clears the failure',
    build: build,
    seed: () => const BoardState(
      postStatus: PostStatus.failed,
      postFailure: WalletFailure('x'),
      transactionHash: '0xh',
    ),
    act: (b) => b.add(const BoardPostAcknowledged()),
    expect: () => [const BoardState()],
  );
}
