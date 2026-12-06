import '../../domain/entities/eth_balance.dart';

/// Network fee as text, e.g. `0.000123 ETH`. A fee too small to show at 9
/// decimals reads `< 0.000000001 ETH` instead of a misleading `0`.
String formatFee(EthBalance fee) {
  if (fee.isZero) return '0 ETH';
  final text = fee.toEthString(maxDecimals: 9);
  if (text == '0') return '< 0.000000001 ETH';
  return '$text ETH';
}
