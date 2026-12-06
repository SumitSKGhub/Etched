import '../error/failure.dart';
import '../result/result.dart';
import 'transaction_status.dart';

/// Waits for a sent transaction to be mined by asking for its receipt again
/// and again. Shared by every feature that sends transactions.
class ConfirmationPoller {
  const ConfirmationPoller({
    this.pollInterval = const Duration(seconds: 3),
    this.timeout = const Duration(minutes: 2),
  });

  final Duration pollInterval;
  final Duration timeout;

  /// [fetchStatus] returns `null` while the transaction is not mined yet.
  /// [mapError] turns a failure of the last attempt into a [Failure].
  Future<Result<TransactionStatus>> wait(
    String transactionHash, {
    required Future<TransactionStatus?> Function(String hash) fetchStatus,
    required Failure Function(Object error) mapError,
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (true) {
      try {
        final status = await fetchStatus(transactionHash);
        if (status != null) return Ok(status);
      } on Object catch (e) {
        // One failed poll is not fatal; keep trying until the deadline.
        if (!DateTime.now().isBefore(deadline)) return Err(mapError(e));
      }
      if (!DateTime.now().isBefore(deadline)) {
        return const Err(NetworkFailure('Confirmation timed out'));
      }
      await Future<void>.delayed(pollInterval);
    }
  }
}
