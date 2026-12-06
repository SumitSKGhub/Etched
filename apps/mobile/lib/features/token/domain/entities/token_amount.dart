import 'package:equatable/equatable.dart';

/// A token quantity in its smallest unit ([raw]), plus how many decimals one
/// whole token has. Always a [BigInt]: never a double, which cannot hold
/// 18-decimal amounts exactly.
class TokenAmount extends Equatable {
  const TokenAmount(this.raw, this.decimals);

  final BigInt raw;
  final int decimals;

  static final _plain = RegExp(r'^(\d+)(?:\.(\d*))?$');

  /// Parses what a user typed ("1.5", "0.000001", "10"). Returns `null` for
  /// anything else: empty text, signs, exponents, spaces inside, a comma, or
  /// more decimal places than the token has (we never round the user's money).
  static TokenAmount? parse(String text, int decimals) {
    final match = _plain.firstMatch(text.trim());
    if (match == null) return null;

    final whole = match.group(1)!;
    final fraction = match.group(2) ?? '';
    if (fraction.length > decimals) return null;

    final digits = whole + fraction.padRight(decimals, '0');
    return TokenAmount(BigInt.parse(digits), decimals);
  }

  bool get isZero => raw == BigInt.zero;

  bool operator >(TokenAmount other) => raw > other.raw;

  /// Text with at most [maxDecimals] decimals, trailing zeros removed.
  /// Truncates, never rounds up, so we never show more than there is.
  String format({int maxDecimals = 6}) {
    final unit = BigInt.from(10).pow(decimals);
    final whole = raw ~/ unit;
    final fraction = (raw % unit).toString().padLeft(decimals, '0');
    final shown = fraction.substring(0, maxDecimals.clamp(0, decimals));
    final trimmed = shown.replaceFirst(RegExp(r'0+$'), '');
    return trimmed.isEmpty ? '$whole' : '$whole.$trimmed';
  }

  @override
  List<Object?> get props => [raw, decimals];
}
