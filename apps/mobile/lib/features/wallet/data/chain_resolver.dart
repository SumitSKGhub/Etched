/// Decides which numeric chain ID to report for a wallet session.
///
/// Pure Dart so it can be unit tested without the wallet SDK.
///
/// The wallet's session lists the chains it *approved* (CAIP-2 ids such as
/// `eip155:11155111`). If the chain we need is approved, the session is usable
/// for it, so we report [expected]. We deliberately do not trust the modal's
/// own "selected chain": that is a UI selection which can default to another
/// network (e.g. Ethereum mainnet) on a fresh connect.
///
/// If [expected] is not approved, report what the wallet has so the UI can
/// say "wrong network". Returns null when nothing can be determined.
int? resolveChainId({
  required int expected,
  required Iterable<String> approvedChains,
  String? selectedChain,
  String? sessionChain,
}) {
  final approved = approvedChains.map(_parseChainId).whereType<int>().toSet();
  if (approved.contains(expected)) return expected;

  return _parseChainId(selectedChain) ??
      _parseChainId(sessionChain) ??
      (approved.isEmpty ? null : approved.first);
}

/// Accepts `eip155:11155111` or a bare `11155111`.
int? _parseChainId(String? raw) {
  if (raw == null) return null;
  return int.tryParse(raw.split(':').last);
}
