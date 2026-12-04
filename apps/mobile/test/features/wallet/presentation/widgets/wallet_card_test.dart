import 'package:bloc_test/bloc_test.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/features/wallet/domain/entities/wallet_session.dart';
import 'package:etched/features/wallet/presentation/bloc/wallet_bloc.dart';
import 'package:etched/features/wallet/presentation/bloc/wallet_event.dart';
import 'package:etched/features/wallet/presentation/bloc/wallet_state.dart';
import 'package:etched/features/wallet/presentation/widgets/wallet_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockWalletBloc extends MockBloc<WalletEvent, WalletState>
    implements WalletBloc {}

void main() {
  late MockWalletBloc bloc;

  setUpAll(() => registerFallbackValue(const WalletStarted()));
  setUp(() => bloc = MockWalletBloc());

  Future<void> pump(WidgetTester tester, WalletState state) async {
    when(() => bloc.state).thenReturn(state);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider<WalletBloc>.value(
            value: bloc,
            child: const WalletCard(),
          ),
        ),
      ),
    );
  }

  testWidgets('Disconnected: tapping Connect dispatches the event', (
    tester,
  ) async {
    await pump(tester, const WalletDisconnected());

    await tester.tap(find.text('Connect wallet'));

    verify(() => bloc.add(const WalletConnectRequested())).called(1);
  });

  testWidgets('Connected: shows short address, network and Disconnect', (
    tester,
  ) async {
    const address = '0xD0c3D1FaCCa4Aed6B0000000000000000000Aed6B';
    await pump(
      tester,
      const WalletConnected(WalletSession(address: address, chainId: 11155111)),
    );

    expect(find.text('0xD0c3…ed6B'), findsOneWidget);
    expect(find.text('Network: Sepolia'), findsOneWidget);

    await tester.tap(find.text('Disconnect'));
    verify(() => bloc.add(const WalletDisconnectRequested())).called(1);
  });

  testWidgets('Connected: copy button puts the FULL address on the clipboard', (
    tester,
  ) async {
    const address = '0xD0c3D1FaCCa4Aed6B0000000000000000000Aed6B';
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pump(
      tester,
      const WalletConnected(WalletSession(address: address, chainId: 11155111)),
    );

    await tester.tap(find.byTooltip('Copy address'));
    await tester.pump();

    expect(copied, address);
    expect(find.text('Address copied'), findsOneWidget);
  });

  testWidgets('WrongNetwork: tells the user to switch to Sepolia', (
    tester,
  ) async {
    await pump(
      tester,
      const WalletWrongNetwork(WalletSession(address: '0xaaa', chainId: 1)),
    );

    expect(
      find.textContaining('Switch your wallet to Sepolia'),
      findsOneWidget,
    );
  });

  testWidgets('Connecting: shows progress and no Connect button', (
    tester,
  ) async {
    await pump(tester, const WalletConnecting());

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Connect wallet'), findsNothing);
  });

  testWidgets('Error: shows the message in a SnackBar', (tester) async {
    whenListen(
      bloc,
      Stream<WalletState>.value(
        const WalletError(WalletFailure('Connection cancelled')),
      ),
      initialState: const WalletDisconnected(),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider<WalletBloc>.value(
            value: bloc,
            child: const WalletCard(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Connection cancelled'), findsOneWidget);
  });
}
