import 'package:etched/app/monitoring_bloc_observer.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/core/monitoring/analytics_service.dart';
import 'package:etched/features/auth/domain/entities/auth_session.dart';
import 'package:etched/features/auth/presentation/bloc/auth_state.dart';
import 'package:etched/features/contract_board/presentation/bloc/board_bloc.dart';
import 'package:etched/features/contract_board/presentation/bloc/board_state.dart';
import 'package:etched/features/token/domain/entities/eth_balance.dart';
import 'package:etched/features/token/domain/entities/token_amount.dart';
import 'package:etched/features/token/domain/entities/transfer_draft.dart';
import 'package:etched/features/token/presentation/bloc/send_token_state.dart';
import 'package:etched/features/wallet/domain/entities/wallet_session.dart';
import 'package:etched/features/wallet/presentation/bloc/wallet_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockBoardBloc extends Mock implements BoardBloc {}

void main() {
  const session = WalletSession(address: '0xaaa', chainId: 11155111);
  final draft = TransferDraft(
    from: '0xfB6916095ca1df60bB79Ce92cE3Ea74c37c5d359',
    recipient: '0x1111111111111111111111111111111111111111',
    amount: TokenAmount.parse('1', 18)!,
    symbol: 'ETCH',
    estimatedFee: EthBalance(BigInt.from(21000)),
  );

  List<String> names(Object? from, Object? to, {Object? bloc}) => [
    for (final e in analyticsEventsFor(bloc ?? Object(), from, to)) e.name,
  ];

  group('wallet', () {
    test('Disconnected -> Connecting: started', () {
      expect(names(const WalletDisconnected(), const WalletConnecting()), [
        AnalyticsEvents.walletConnectStarted,
      ]);
    });

    test('Connecting -> Connected: succeeded', () {
      expect(names(const WalletConnecting(), const WalletConnected(session)), [
        AnalyticsEvents.walletConnectSucceeded,
      ]);
    });

    test('Connecting -> Error: failed', () {
      expect(
        names(const WalletConnecting(), const WalletError(WalletFailure('no'))),
        [AnalyticsEvents.walletConnectFailed],
      );
    });

    test('restoring a saved session is not a connect', () {
      expect(
        names(const WalletInitial(), const WalletConnected(session)),
        isEmpty,
      );
    });
  });

  group('login', () {
    test('SigningIn -> SignedIn: login succeeded', () {
      expect(
        names(
          const AuthSigningIn(),
          const AuthSignedIn(AuthSession(address: '0xaaa', token: 't')),
        ),
        [AnalyticsEvents.siweLoginSucceeded],
      );
    });

    test('restoring a saved login is not counted', () {
      expect(
        names(
          const AuthInitial(),
          const AuthSignedIn(AuthSession(address: '0xaaa', token: 't')),
        ),
        isEmpty,
      );
    });
  });

  group('token send', () {
    test('-> Confirming: tx_sent with kind token', () {
      final events = analyticsEventsFor(
        Object(),
        SendAwaitingWallet(draft),
        SendConfirming(draft, '0xh'),
      );

      expect(events.single.name, AnalyticsEvents.txSent);
      expect(events.single.parameters, {'kind': 'token'});
    });

    test('Confirming -> Succeeded: tx_confirmed', () {
      expect(names(SendConfirming(draft, '0xh'), SendSucceeded(draft, '0xh')), [
        AnalyticsEvents.txConfirmed,
      ]);
    });

    test('Confirming -> Failed: tx_failed', () {
      expect(
        names(
          SendConfirming(draft, '0xh'),
          SendFailed(
            draft,
            const ChainFailure('reverted'),
            transactionHash: '0xh',
          ),
        ),
        [AnalyticsEvents.txFailed],
      );
    });

    test('wallet rejection (never confirming) logs nothing', () {
      expect(
        names(
          SendAwaitingWallet(draft),
          SendFailed(draft, const WalletFailure('rejected')),
        ),
        isEmpty,
      );
    });

    test('no event carries an address, hash or amount', () {
      final events = analyticsEventsFor(
        Object(),
        SendAwaitingWallet(draft),
        SendConfirming(draft, '0xh'),
      );

      expect(events.single.parameters.toString(), isNot(contains('0x')));
    });
  });

  group('board post', () {
    final bloc = MockBoardBloc();

    test('-> confirming: tx_sent with kind board', () {
      final events = analyticsEventsFor(
        bloc,
        const BoardState(postStatus: PostStatus.awaitingWallet),
        const BoardState(postStatus: PostStatus.confirming),
      );

      expect(events.single.name, AnalyticsEvents.txSent);
      expect(events.single.parameters, {'kind': 'board'});
    });

    test('confirming -> success: message_posted and tx_confirmed', () {
      expect(
        names(
          const BoardState(postStatus: PostStatus.confirming),
          const BoardState(postStatus: PostStatus.success),
          bloc: bloc,
        ),
        [AnalyticsEvents.messagePosted, AnalyticsEvents.txConfirmed],
      );
    });

    test('confirming -> failed: tx_failed', () {
      expect(
        names(
          const BoardState(postStatus: PostStatus.confirming),
          const BoardState(postStatus: PostStatus.failed),
          bloc: bloc,
        ),
        [AnalyticsEvents.txFailed],
      );
    });

    test('refreshing the list logs nothing', () {
      expect(
        names(
          const BoardState(),
          const BoardState(isLoading: true),
          bloc: bloc,
        ),
        isEmpty,
      );
    });
  });
}
