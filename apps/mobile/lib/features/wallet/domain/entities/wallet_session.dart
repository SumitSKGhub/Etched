import 'package:equatable/equatable.dart';

/// What the app knows about a connected wallet. Plain Dart: no SDK types.
class WalletSession extends Equatable {
  const WalletSession({required this.address, required this.chainId});

  /// EIP-55 checksummed account address, e.g. `0xAbC...`.
  final String address;

  /// Numeric EVM chain ID the wallet is on (Sepolia = 11155111).
  final int chainId;

  @override
  List<Object?> get props => [address, chainId];
}
