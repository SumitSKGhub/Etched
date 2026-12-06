import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:reown_appkit/reown_appkit.dart';

import '../../domain/entities/wallet_session.dart';
import 'wallet_data_source.dart';

/// [WalletDataSource] backed by Reown AppKit (WalletConnect). The only file in
/// the app that imports `reown_appkit`.
///
/// The modal needs a [BuildContext] (with a Navigator and Overlay above it) to
/// show the wallet picker, so the context is requested lazily through
/// [contextProvider] instead of being passed at construction.
class ReownWalletDataSource implements WalletDataSource {
  ReownWalletDataSource({
    required this.projectId,
    required this.chainId,
    required this.contextProvider,
  });

  final String projectId;
  final int chainId;
  final BuildContext Function() contextProvider;

  static const _namespace = 'eip155';

  final _controller = StreamController<WalletSession?>.broadcast();
  ReownAppKitModal? _modal;

  String get _caipChain => '$_namespace:$chainId';

  Future<ReownAppKitModal> _ensureModal() async {
    final existing = _modal;
    if (existing != null) return existing;

    if (projectId.isEmpty) {
      throw const WalletSdkException(
        'REOWN_PROJECT_ID is empty. Run with --dart-define-from-file.',
      );
    }

    final modal = ReownAppKitModal(
      context: contextProvider(),
      projectId: projectId,
      metadata: const PairingMetadata(
        name: 'Etched',
        description: 'Sepolia testnet dApp (portfolio project)',
        url: 'https://github.com/SumitSKGhub/Etched',
        icons: [],
        redirect: Redirect(native: 'etched://', universal: null),
      ),
      // Only ask wallets for Sepolia and the few methods we use.
      optionalNamespaces: {
        _namespace: RequiredNamespace(
          chains: [_caipChain],
          methods: const ['personal_sign', 'eth_sendTransaction'],
          events: const ['chainChanged', 'accountsChanged'],
        ),
      },
      // Keep the session when the widget that created the modal goes away.
      disconnectOnDispose: false,
    );

    try {
      await modal.init();
    } on Object catch (e) {
      throw WalletSdkException('Wallet SDK failed to start: $e');
    }

    void publish([Object? _]) => _controller.add(_toSession(modal));
    modal.onModalConnect.subscribe(publish);
    modal.onModalUpdate.subscribe(publish);
    modal.onModalNetworkChange.subscribe(publish);
    modal.onModalDisconnect.subscribe((_) => _controller.add(null));
    modal.onSessionExpireEvent.subscribe((_) => _controller.add(null));

    return _modal = modal;
  }

  @override
  Future<WalletSession> connect() async {
    final modal = await _ensureModal();

    // Already connected: reuse the session. openModalView() would show the
    // account page instead of the wallet list.
    final current = _toSession(modal);
    if (current != null) return current;

    final failure = Completer<Object>();
    void onError(ModalError? e) {
      if (failure.isCompleted || e == null) return;
      failure.complete(
        e is WalletNotInstalled
            ? const WalletNotInstalledException()
            : WalletSdkException(e.message),
      );
    }

    modal.onModalError.subscribe(onError);
    try {
      // Completes when the sheet closes: after approval or when dismissed.
      await modal.openModalView();
    } finally {
      modal.onModalError.unsubscribe(onError);
    }

    final session = _toSession(modal);
    if (session != null) return session;
    if (failure.isCompleted) throw await failure.future;
    throw const WalletConnectionCancelledException();
  }

  @override
  Future<void> disconnect() async {
    final modal = _modal;
    if (modal == null) return;
    try {
      await modal.disconnect();
    } on Object catch (e) {
      throw WalletSdkException('Disconnect failed: $e');
    }
    _controller.add(null);
  }

  @override
  Future<WalletSession?> restoreSession() async {
    final modal = await _ensureModal();
    final session = _toSession(modal);
    if (session != null && kDebugMode) unawaited(_probeSession(modal));
    return session;
  }

  /// Debug-only diagnostic: asks the wallet whether the restored session is
  /// still alive and logs the outcome. Does NOT change app state. Used to
  /// learn how a stale session behaves before deciding on a real fix.
  Future<void> _probeSession(ReownAppKitModal modal) async {
    final topic = modal.session?.topic;
    if (topic == null) return;
    final stopwatch = Stopwatch()..start();
    try {
      await modal.appKit!
          .ping(topic: topic)
          .timeout(const Duration(seconds: 15));
      debugPrint(
        '[wallet] session ping OK in ${stopwatch.elapsedMilliseconds} ms',
      );
    } on TimeoutException {
      debugPrint(
        '[wallet] session ping TIMEOUT (wallet did not answer in 15s)',
      );
    } on Object catch (e) {
      debugPrint('[wallet] session ping FAILED: ${e.runtimeType}');
    }
  }

  @override
  Stream<WalletSession?> get sessionChanges => _controller.stream;

  /// Maps the SDK session to our entity. Returns null when not connected.
  WalletSession? _toSession(ReownAppKitModal modal) {
    final session = modal.session;
    if (session == null || !modal.isConnected) return null;

    final rawAddress = session.getAddress(_namespace);
    if (rawAddress == null) return null;

    final rawChain = modal.selectedChain?.chainId ?? session.chainId;
    final parsedChain = int.tryParse(rawChain.split(':').last);
    if (parsedChain == null) return null;

    return WalletSession(
      address: EthereumAddress.fromHex(rawAddress).eip55With0x,
      chainId: parsedChain,
    );
  }
}
