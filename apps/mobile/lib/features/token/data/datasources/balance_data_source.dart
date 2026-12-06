/// Reads balances from the chain. May throw network or RPC exceptions;
/// the repository maps them to Failures.
abstract interface class BalanceDataSource {
  /// Balance in wei.
  Future<BigInt> getBalanceWei(String address);
}
