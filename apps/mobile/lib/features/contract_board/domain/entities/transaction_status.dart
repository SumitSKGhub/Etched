/// Where a transaction we sent is in its life.
enum TransactionStatus {
  /// Sent, not yet in a block.
  pending,

  /// Mined and succeeded.
  confirmed,

  /// Mined but reverted (gas is still spent), or never mined in time.
  failed,
}
