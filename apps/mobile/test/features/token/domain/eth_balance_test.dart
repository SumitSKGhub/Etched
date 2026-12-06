import 'package:etched/features/token/domain/entities/eth_balance.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final oneEth = BigInt.from(10).pow(18);

  String fmt(BigInt wei, {int decimals = 6}) =>
      EthBalance(wei).toEthString(maxDecimals: decimals);

  test('zero is "0" and isZero', () {
    expect(fmt(BigInt.zero), '0');
    expect(EthBalance(BigInt.zero).isZero, isTrue);
  });

  test('whole ETH has no decimals', () {
    expect(fmt(oneEth), '1');
    expect(fmt(oneEth * BigInt.from(25)), '25');
  });

  test('fractions are trimmed of trailing zeros', () {
    expect(fmt(oneEth ~/ BigInt.from(2)), '0.5');
    expect(fmt(oneEth ~/ BigInt.from(20)), '0.05');
  });

  test('truncates instead of rounding', () {
    // 0.0499999999 ETH must not display as 0.05.
    final wei = BigInt.parse('49999999900000000');
    expect(fmt(wei), '0.049999');
  });

  test('a tiny amount below the precision shows as 0', () {
    expect(fmt(BigInt.from(1000)), '0');
  });

  test('exact wei is preserved with 18 decimals', () {
    expect(fmt(BigInt.one, decimals: 18), '0.000000000000000001');
  });

  test('large balances stay exact (no double rounding)', () {
    final wei = BigInt.parse('123456789012345678901234567890');
    expect(fmt(wei), '123456789012.345678');
  });
}
