import 'package:bloc_test/bloc_test.dart';
import 'package:etched/core/di/service_locator.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/features/contract_board/domain/entities/board_message.dart';
import 'package:etched/features/contract_board/presentation/bloc/board_bloc.dart';
import 'package:etched/features/contract_board/presentation/bloc/board_event.dart';
import 'package:etched/features/contract_board/presentation/bloc/board_state.dart';
import 'package:etched/features/contract_board/presentation/pages/board_page.dart';
import 'package:etched/features/wallet/domain/entities/wallet_session.dart';
import 'package:etched/features/wallet/presentation/bloc/wallet_bloc.dart';
import 'package:etched/features/wallet/presentation/bloc/wallet_event.dart';
import 'package:etched/features/wallet/presentation/bloc/wallet_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockBoardBloc extends MockBloc<BoardEvent, BoardState>
    implements BoardBloc {}

class MockWalletBloc extends MockBloc<WalletEvent, WalletState>
    implements WalletBloc {}

final message = BoardMessage(
  id: 1,
  author: '0xfB6916095ca1df60bB79Ce92cE3Ea74c37c5d359',
  text: 'gm sepolia',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000000),
);

void main() {
  late MockBoardBloc board;
  late MockWalletBloc wallet;

  setUpAll(() {
    registerFallbackValue(const BoardRefreshed());
  });

  setUp(() {
    board = MockBoardBloc();
    wallet = MockWalletBloc();
    sl.registerFactory<BoardBloc>(() => board);
  });

  tearDown(() => sl.reset());

  Future<void> pump(
    WidgetTester tester, {
    required BoardState boardState,
    WalletState walletState = const WalletDisconnected(),
  }) async {
    when(() => board.state).thenReturn(boardState);
    when(() => wallet.state).thenReturn(walletState);
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<WalletBloc>.value(
          value: wallet,
          child: const BoardPage(),
        ),
      ),
    );
  }

  const connected = WalletConnected(
    WalletSession(address: '0xaaa', chainId: 11155111),
  );

  testWidgets('requests messages when opened', (tester) async {
    await pump(tester, boardState: const BoardState());

    verify(() => board.add(const BoardRefreshed())).called(1);
  });

  testWidgets('shows messages', (tester) async {
    await pump(tester, boardState: BoardState(messages: [message]));

    expect(find.text('gm sepolia'), findsOneWidget);
  });

  testWidgets('empty board shows a hint', (tester) async {
    await pump(tester, boardState: const BoardState());

    expect(find.textContaining('No messages yet'), findsOneWidget);
  });

  testWidgets('load error shows message and Retry re-requests', (tester) async {
    await pump(
      tester,
      boardState: const BoardState(loadFailure: NetworkFailure('offline')),
    );

    expect(find.text('offline'), findsOneWidget);
    await tester.tap(find.text('Retry'));

    // once on open, once from Retry
    verify(() => board.add(const BoardRefreshed())).called(2);
  });

  testWidgets('not connected: composer is disabled with a hint', (
    tester,
  ) async {
    await pump(tester, boardState: const BoardState());

    expect(
      find.text('Connect your wallet on Sepolia to post.'),
      findsOneWidget,
    );
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('connected: typing then Post dispatches the text', (
    tester,
  ) async {
    await pump(tester, boardState: const BoardState(), walletState: connected);

    await tester.enterText(find.byType(TextField), 'hello');
    await tester.pump();
    await tester.tap(find.text('Post'));

    verify(() => board.add(const BoardMessageSubmitted('hello', from: '0xaaa')))
        .called(1);
  });

  testWidgets('over 280 bytes: counter shows and Post stays disabled', (
    tester,
  ) async {
    await pump(tester, boardState: const BoardState(), walletState: connected);

    await tester.enterText(find.byType(TextField), 'a' * 281);
    await tester.pump();

    expect(find.text('Too long'), findsOneWidget);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('emoji count as 4 bytes each toward the limit', (tester) async {
    await pump(tester, boardState: const BoardState(), walletState: connected);

    await tester.enterText(find.byType(TextField), '😀' * 3);
    await tester.pump();

    expect(find.text('12 / 280'), findsOneWidget);
  });

  testWidgets('while posting: Post disabled and status text shown', (
    tester,
  ) async {
    await pump(
      tester,
      boardState: const BoardState(postStatus: PostStatus.awaitingWallet),
      walletState: connected,
    );

    expect(find.textContaining('Approve the transaction'), findsOneWidget);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });
}
