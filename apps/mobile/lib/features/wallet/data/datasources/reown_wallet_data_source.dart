import 'dart:async';
import 'dart:convert';

import 'package:convert/convert.dart' show hex;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:reown_appkit/reown_appkit.dart';

import '../../domain/entities/wallet_session.dart';
import '../chain_resolver.dart';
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

    _logChains(modal);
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
    _logChains(modal);
    return _toSession(modal);
  }

  @override
  Stream<WalletSession?> get sessionChanges => _controller.stream;

  @override
  Future<String> sendTransaction({required String to, required String data}) =>
      _request(
        method: 'eth_sendTransaction',
        buildParams: (session) => [
          {'from': session.address, 'to': to, 'data': data, 'value': '0x0'},
        ],
        resultName: 'transaction hash',
      );

  @override
  Future<String> signMessage(String message) => _request(
    method: 'personal_sign',
    // personal_sign takes [message, signer]. The message goes as 0x-hex of its
    // UTF-8 bytes; wallets decode it and show the readable text.
    buildParams: (session) => [
      '0x${hex.encode(utf8.encode(message))}',
      session.address,
    ],
    resultName: 'signature',
  );

  /// Sends one signing request to the connected wallet and returns its string
  /// result. Always pinned to our chain: the wallet may have approved mainnet
  /// too, so we never rely on its "selected" chain.
  Future<String> _request({
    required String method,
    required Object Function(WalletSession session) buildParams,
    required String resultName,
  }) async {
    final modal = await _ensureModal();
    final session = _toSession(modal);
    final topic = modal.session?.topic;
    if (session == null || topic == null) {
      throw const WalletSdkException('Wallet is not connected');
    }
    if (session.chainId != chainId) {
      throw const WalletSdkException('Wallet is on the wrong network');
    }

    try {
      // Opens the wallet app for approval.
      final result = await modal.request(
        topic: topic,
        chainId: _caipChain,
        request: SessionRequestParams(
          method: method,
          params: buildParams(session),
        ),
      );
      if (result is String && result.startsWith('0x')) return result;
      throw WalletSdkException('Wallet returned no $resultName');
    } on WalletSdkException {
      rethrow;
    } on Object catch (e) {
      // User rejection arrives as a sign error with code 4001 / 5000.
      final text = e.toString().toLowerCase();
      if (text.contains('reject') ||
          text.contains('denied') ||
          text.contains('4001') ||
          text.contains('5000')) {
        throw const WalletRequestRejectedException();
      }
      throw WalletSdkException('$method failed: $e');
    }
  }

  /// Debug-only: logs which chains the wallet approved, to help diagnose
  /// "wrong network" reports. Chain ids are public, nothing sensitive.
  void _logChains(ReownAppKitModal modal) {
    if (!kDebugMode) return;
    final session = modal.session;
    debugPrint(
      '[wallet] approved=${session?.getApprovedChains(namespace: _namespace)} '
      'selected=${modal.selectedChain?.chainId} '
      'sessionChain=${session?.chainId}',
    );
  }

  /// Maps the SDK session to our entity. Returns null when not connected.
  WalletSession? _toSession(ReownAppKitModal modal) {
    final session = modal.session;
    if (session == null || !modal.isConnected) return null;

    final rawAddress = session.getAddress(_namespace);
    if (rawAddress == null) return null;

    final resolved = resolveChainId(
      expected: chainId,
      approvedChains: session.getApprovedChains(namespace: _namespace) ?? [],
      selectedChain: modal.selectedChain?.chainId,
      sessionChain: session.chainId,
    );
    if (resolved == null) return null;

    return WalletSession(
      address: EthereumAddress.fromHex(rawAddress).eip55With0x,
      chainId: resolved,
    );
  }
}
