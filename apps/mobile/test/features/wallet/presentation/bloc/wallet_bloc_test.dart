import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/core/result/result.dart';
import 'package:etched/features/wallet/domain/entities/wallet_session.dart';
import 'package:etched/features/wallet/domain/usecases/connect_wallet.dart';
import 'package:etched/features/wallet/domain/usecases/disconnect_wallet.dart';
import 'package:etched/features/wallet/domain/usecases/restore_wallet_session.dart';
import 'package:etched/features/wallet/domain/usecases/watch_wallet_session.dart';
import 'package:etched/features/wallet/presentation/bloc/wallet_bloc.dart';
import 'package:etched/features/wallet/presentation/bloc/wallet_event.dart';
import 'package:etched/features/wallet/presentation/bloc/wallet_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockConnectWallet extends Mock implements ConnectWallet {}

class MockDisconnectWallet extends Mock implements DisconnectWallet {}

class MockRestoreWalletSession extends Mock implements RestoreWalletSession {}

class MockWatchWalletSession extends Mock implements WatchWalletSession {}

void main() {
  const sepolia = 11155111;
  const onSepolia = WalletSession(address: '0xaaa', chainId: sepolia);
  const onMainnet = WalletSession(address: '0xaaa', chainId: 1);

  late MockConnectWallet connect;
  late MockDisconnectWallet disconnect;
  late MockRestoreWalletSession restore;
  late MockWatchWalletSession watch;
  late StreamController<WalletSession?> changes;

  setUp(() {
    connect = MockConnectWallet();
    disconnect = MockDisconnectWallet();
    restore = MockRestoreWalletSession();
    watch = MockWatchWalletSession();
    changes = StreamController<WalletSession?>.broadcast();
    when(() => watch()).thenAnswer((_) => changes.stream);
  });

  tearDown(() => changes.close());

  WalletBloc build() => WalletBloc(
    connectWallet: connect,
    disconnectWallet: disconnect,
    restoreWalletSession: restore,
    watchWalletSession: watch,
    expectedChainId: sepolia,
  );

  test('starts as WalletInitial', () {
    expect(build().state, const WalletInitial());
  });

  group('WalletStarted', () {
    blocTest<WalletBloc, WalletState>(
      'no saved session -> Disconnected',
      setUp: () =>
          when(() => restore())
              .thenAnswer((_) async => const Ok<WalletSession?>(null)),
      build: build,
      act: (bloc) => bloc.add(const WalletStarted()),
      expect: () => [const WalletDisconnected()],
    );

    blocTest<WalletBloc, WalletState>(
      'saved session on Sepolia -> Connected',
      setUp: () =>
          when(() => restore())
              .thenAnswer((_) async => const Ok<WalletSession?>(onSepolia)),
      build: build,
      act: (bloc) => bloc.add(const WalletStarted()),
      expect: () => [const WalletConnected(onSepolia)],
    );

    blocTest<WalletBloc, WalletState>(
      'saved session on another chain -> WrongNetwork',
      setUp: () =>
          when(() => restore())
              .thenAnswer((_) async => const Ok<WalletSession?>(onMainnet)),
      build: build,
      act: (bloc) => bloc.add(const WalletStarted()),
      expect: () => [const WalletWrongNetwork(onMainnet)],
    );

    blocTest<WalletBloc, WalletState>(
      'restore failure -> Error',
      setUp: () => when(() => restore()).thenAnswer(
        (_) async => const Err<WalletSession?>(StorageFailure('bad cache')),
      ),
      build: build,
      act: (bloc) => bloc.add(const WalletStarted()),
      expect: () => [const WalletError(StorageFailure('bad cache'))],
    );
  });

  group('WalletConnectRequested', () {
    blocTest<WalletBloc, WalletState>(
      'success on Sepolia -> Connecting, Connected',
      setUp: () =>
          when(() => connect()).thenAnswer((_) async => const Ok(onSepolia)),
      build: build,
      act: (bloc) => bloc.add(const WalletConnectRequested()),
      expect: () => [
        const WalletConnecting(),
        const WalletConnected(onSepolia),
      ],
    );

    blocTest<WalletBloc, WalletState>(
      'wrong chain -> Connecting, WrongNetwork',
      setUp: () =>
          when(() => connect()).thenAnswer((_) async => const Ok(onMainnet)),
      build: build,
      act: (bloc) => bloc.add(const WalletConnectRequested()),
      expect: () => [
        const WalletConnecting(),
        const WalletWrongNetwork(onMainnet),
      ],
    );

    blocTest<WalletBloc, WalletState>(
      'user cancels -> Connecting, Error',
      setUp: () => when(() => connect()).thenAnswer(
        (_) async => const Err(WalletFailure('Connection cancelled')),
      ),
      build: build,
      act: (bloc) => bloc.add(const WalletConnectRequested()),
      expect: () => [
        const WalletConnecting(),
        const WalletError(WalletFailure('Connection cancelled')),
      ],
    );

    blocTest<WalletBloc, WalletState>(
      'double tap is dropped: connect runs once',
      setUp: () => when(() => connect()).thenAnswer((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return const Ok(onSepolia);
      }),
      build: build,
      act: (bloc) => bloc
        ..add(const WalletConnectRequested())
        ..add(const WalletConnectRequested()),
      wait: const Duration(milliseconds: 60),
      expect: () => [
        const WalletConnecting(),
        const WalletConnected(onSepolia),
      ],
      verify: (_) => verify(() => connect()).called(1),
    );
  });

  group('WalletDisconnectRequested', () {
    blocTest<WalletBloc, WalletState>(
      'success -> Disconnected',
      setUp: () =>
          when(() => disconnect())
              .thenAnswer((_) async => const Ok<void>(null)),
      build: build,
      act: (bloc) => bloc.add(const WalletDisconnectRequested()),
      expect: () => [const WalletDisconnected()],
    );

    blocTest<WalletBloc, WalletState>(
      'failure -> Error',
      setUp: () => when(
        () => disconnect(),
      ).thenAnswer((_) async => const Err<void>(WalletFailure('relay down'))),
      build: build,
      act: (bloc) => bloc.add(const WalletDisconnectRequested()),
      expect: () => [const WalletError(WalletFailure('relay down'))],
    );
  });

  group('session changes from the wallet side', () {
    blocTest<WalletBloc, WalletState>(
      'chain switched away from Sepolia -> WrongNetwork',
      setUp: () =>
          when(() => restore())
              .thenAnswer((_) async => const Ok<WalletSession?>(onSepolia)),
      build: build,
      act: (bloc) async {
        bloc.add(const WalletStarted());
        await Future<void>.delayed(Duration.zero);
        changes.add(onMainnet);
      },
      wait: const Duration(milliseconds: 20),
      expect: () => [
        const WalletConnected(onSepolia),
        const WalletWrongNetwork(onMainnet),
      ],
    );

    blocTest<WalletBloc, WalletState>(
      'wallet ends the session -> Disconnected',
      setUp: () =>
          when(() => restore())
              .thenAnswer((_) async => const Ok<WalletSession?>(onSepolia)),
      build: build,
      act: (bloc) async {
        bloc.add(const WalletStarted());
        await Future<void>.delayed(Duration.zero);
        changes.add(null);
      },
      wait: const Duration(milliseconds: 20),
      expect: () => [
        const WalletConnected(onSepolia),
        const WalletDisconnected(),
      ],
    );
  });
}
