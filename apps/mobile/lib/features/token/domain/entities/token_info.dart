import 'package:equatable/equatable.dart';

/// What we need to know about an ERC-20 to show and parse amounts.
class TokenInfo extends Equatable {
  const TokenInfo({required this.symbol, required this.decimals});

  final String symbol;

  /// How many decimal places one whole token has (18 for ETCH).
  final int decimals;

  @override
  List<Object?> get props => [symbol, decimals];
}
