import 'package:equatable/equatable.dart';

/// An amount of native ETH, kept in wei (1 ETH = 10^18 wei) as a [BigInt].
/// Never a double: floating point cannot represent wei exactly.
class EthBalance extends Equatable {
  const EthBalance(this.wei);

  final BigInt wei;

  static final BigInt _weiPerEth = BigInt.from(10).pow(18);

  bool get isZero => wei == BigInt.zero;

  /// Human text in ETH with at most [maxDecimals] decimals, trailing zeros
  /// removed. Truncates instead of rounding so we never show more than the
  /// user has (e.g. 0.0499999 ETH is not shown as 0.05).
  String toEthString({int maxDecimals = 6}) {
    final whole = wei ~/ _weiPerEth;
    final fraction = (wei % _weiPerEth).toString().padLeft(18, '0');
    final decimals = fraction.substring(0, maxDecimals.clamp(0, 18));
    final trimmed = decimals.replaceFirst(RegExp(r'0+$'), '');
    return trimmed.isEmpty ? '$whole' : '$whole.$trimmed';
  }

  @override
  List<Object?> get props => [wei];
}
