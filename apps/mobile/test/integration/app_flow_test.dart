import 'package:etched/app/app.dart';
import 'package:etched/core/config/app_config.dart';
import 'package:etched/core/di/service_locator.dart';
import 'package:etched/core/security/biometric_gate.dart';
import 'package:etched/core/security/token_store.dart';
import 'package:etched/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:etched/features/contract_board/data/datasources/board_data_source.dart';
import 'package:etched/features/history/data/datasources/history_local_data_source.dart';
import 'package:etched/features/history/data/datasources/receipt_data_source.dart';
import 'package:etched/features/token/data/datasources/balance_data_source.dart';
import 'package:etched/features/token/data/datasources/token_data_source.dart';
import 'package:etched/features/wallet/data/datasources/wallet_data_source.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

/// Happy path through the whole app: real router, blocs, use cases and
/// repositories. Only the outer edges (wallet, chain, API, disk, biometrics)
/// are fakes, so no network, phone or blockchain is needed.
///
/// Run with: flutter test test/integration
void main() {
  late FakeChain chain;

  setUp(() async {
    await sl.reset();
    chain = FakeChain();
    setupLocator(
      AppConfig.dev(),
      contextProvider: () => throw StateError('wallet picker not used'),
    );
    // Swap every edge for a fake before anything resolves it.
    sl
      ..unregister<WalletDataSource>()
      ..registerSingleton<WalletDataSource>(FakeChainWallet(chain))
      ..unregister<BalanceDataSource>()
      ..registerSingleton<BalanceDataSource>(FakeBalanceDataSource(chain))
      ..unregister<TokenDataSource>()
      ..registerSingleton<TokenDataSource>(FakeTokenDataSource(chain))
      ..unregister<BoardDataSource>()
      ..registerSingleton<BoardDataSource>(FakeBoardDataSource(chain))
      ..unregister<ReceiptDataSource>()
      ..registerSingleton<ReceiptDataSource>(FakeReceiptDataSource(chain))
      ..unregister<HistoryLocalDataSource>()
      ..registerSingleton<HistoryLocalDataSource>(InMemoryHistoryDataSource())
      ..unregister<AuthRemoteDataSource>()
      ..registerSingleton<AuthRemoteDataSource>(FakeAuthRemote())
      ..unregister<TokenStore>()
      ..registerSingleton<TokenStore>(InMemoryTokenStore())
      ..unregister<BiometricGate>()
      ..registerSingleton<BiometricGate>(ApprovingGate());
  });

  testWidgets(
    'connect, sign in, send tokens, post a message, see both in history',
    (tester) async {
      // Tall screen so every Home card is on screen (the list is lazy).
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(EtchedApp(config: AppConfig.dev()));
      await tester.pumpAndSettle();

      // 1. Connect the wallet.
      await tester.tap(find.text('Connect wallet'));
      await tester.pumpAndSettle();
      expect(find.text('Network: Sepolia'), findsOneWidget);
      expect(find.text('10 ETCH'), findsOneWidget);

      // 2. Sign in with Ethereum.
      await tester.tap(find.text('Sign in with Ethereum'));
      await tester.pumpAndSettle();
      expect(find.text('Sign out'), findsOneWidget);

      // 3. Send 2.5 tokens: form -> confirm screen -> done.
      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Recipient address'),
        recipientAddress,
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Amount (ETCH)'),
        '2.5',
      );
      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();
      expect(find.text(recipientAddress), findsOneWidget);
      await tester.tap(find.text('Confirm and send'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('7.5 ETCH'), findsOneWidget);

      // 4. Post a message on the board.
      await tester.tap(find.text('Message board'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'hello etched');
      await tester.pump();
      await tester.tap(find.text('Post'));
      await tester.pumpAndSettle();
      expect(find.text('hello etched'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // 5. Both transactions are in history, confirmed.
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(find.text('Sent 2.5 ETCH to 0x5aAe…eAed'), findsOneWidget);
      expect(find.text('Posted "hello etched"'), findsOneWidget);
      expect(find.text('Confirmed'), findsNWidgets(2));
    },
  );
}
