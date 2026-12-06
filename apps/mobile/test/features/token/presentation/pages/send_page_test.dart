import 'package:bloc_test/bloc_test.dart';
import 'package:etched/core/di/service_locator.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/features/token/domain/entities/eth_balance.dart';
import 'package:etched/features/token/domain/entities/token_amount.dart';
import 'package:etched/features/token/domain/entities/token_balance.dart';
import 'package:etched/features/token/domain/entities/token_info.dart';
import 'package:etched/features/token/domain/entities/transfer_draft.dart';
import 'package:etched/features/token/presentation/bloc/send_token_bloc.dart';
import 'package:etched/features/token/presentation/bloc/send_token_event.dart';
import 'package:etched/features/token/presentation/bloc/send_token_state.dart';
import 'package:etched/features/token/presentation/pages/send_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSendBloc extends MockBloc<SendTokenEvent, SendTokenState>
    implements SendTokenBloc {}

const me = '0xfB6916095ca1df60bB79Ce92cE3Ea74c37c5d359';
const other = '0x5aAeb6053F3E94C9b9A09f33669435E7Ef1BeAed';

final balance = TokenBalance(
  info: const TokenInfo(symbol: 'ETCH', decimals: 18),
  amount: TokenAmount.parse('10', 18)!,
);

final draft = TransferDraft(
  from: '0xfB6916095ca1df60bB79Ce92cE3Ea74c37c5d359',
  recipient: other,
  amount: TokenAmount.parse('1.5', 18)!,
  symbol: 'ETCH',
  estimatedFee: EthBalance(BigInt.parse('123000000000000')),
);

void main() {
  late MockSendBloc bloc;

  setUpAll(() => registerFallbackValue(const SendConfirmed()));

  setUp(() {
    bloc = MockSendBloc();
    sl.registerFactory<SendTokenBloc>(() => bloc);
  });

  tearDown(() => sl.reset());

  Future<void> pump(WidgetTester tester, SendTokenState state) async {
    when(() => bloc.state).thenReturn(state);
    await tester.pumpWidget(
      MaterialApp(
        home: SendPage(
          args: SendArgs(address: me, balance: balance),
        ),
      ),
    );
  }

  group('form', () {
    testWidgets('shows balance; Review dispatches the typed values', (
      tester,
    ) async {
      await pump(tester, const SendInitial());
      expect(find.text('Balance: 10 ETCH'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Recipient address'),
        other,
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Amount (ETCH)'),
        '1.5',
      );
      await tester.tap(find.text('Review'));

      verify(
        () => bloc.add(
          SendReviewRequested(
            from: me,
            recipient: other,
            amountText: '1.5',
            balance: balance,
          ),
        ),
      ).called(1);
    });

    testWidgets('Max fills the whole balance', (tester) async {
      await pump(tester, const SendInitial());

      await tester.tap(find.text('Max'));
      await tester.pump();

      expect(
        tester
            .widget<TextField>(find.widgetWithText(TextField, 'Amount (ETCH)'))
            .controller!
            .text,
        '10',
      );
    });

    testWidgets('validation error is shown under the form', (tester) async {
      await pump(
        tester,
        const SendPrepareFailed(ValidationFailure('Cannot send to yourself')),
      );

      expect(find.text('Cannot send to yourself'), findsOneWidget);
    });

    testWidgets('while preparing: Review is disabled', (tester) async {
      await pump(tester, const SendPreparing());

      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
    });
  });

  group('confirm screen', () {
    testWidgets('shows full recipient, amount and fee', (tester) async {
      await pump(tester, SendReady(draft));

      expect(find.text(other), findsOneWidget); // full address, not shortened
      expect(find.text('1.5 ETCH'), findsOneWidget);
      expect(find.text('0.000123 ETH'), findsOneWidget);
    });

    testWidgets('Confirm sends the event, Edit goes back', (tester) async {
      await pump(tester, SendReady(draft));

      await tester.tap(find.text('Confirm and send'));
      await tester.tap(find.text('Edit'));

      verify(() => bloc.add(const SendConfirmed())).called(1);
      verify(() => bloc.add(const SendEditRequested())).called(1);
    });
  });

  group('status', () {
    testWidgets('awaiting wallet', (tester) async {
      await pump(tester, SendAwaitingWallet(draft));
      expect(find.text('Waiting for your wallet'), findsOneWidget);
    });

    testWidgets('confirming shows Pending and the hash with explorer link', (
      tester,
    ) async {
      await pump(tester, SendConfirming(draft, '0xhash123'));

      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('0xhash123'), findsOneWidget);
      expect(find.text('View on Etherscan'), findsOneWidget);
    });

    testWidgets('succeeded', (tester) async {
      await pump(tester, SendSucceeded(draft, '0xhash123'));

      expect(find.text('Confirmed'), findsOneWidget);
      expect(find.text('Sent 1.5 ETCH.'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
    });

    testWidgets('failed: message, Back, and no hash when never sent', (
      tester,
    ) async {
      await pump(
        tester,
        SendFailed(draft, const WalletFailure('Request rejected in wallet')),
      );

      expect(find.text('Not sent'), findsOneWidget);
      expect(find.text('Request rejected in wallet'), findsOneWidget);
      expect(find.text('View on Etherscan'), findsNothing);
      await tester.tap(find.text('Back'));
      verify(() => bloc.add(const SendEditRequested())).called(1);
    });
  });
}
