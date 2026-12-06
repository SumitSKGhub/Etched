import 'package:etched/features/token/domain/entities/token_amount.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  BigInt big(String s) => BigInt.parse(s);

  group('parse (18 decimals)', () {
    test('whole number', () {
      expect(TokenAmount.parse('10', 18)!.raw, big('10000000000000000000'));
    });

    test('decimal', () {
      expect(TokenAmount.parse('1.5', 18)!.raw, big('1500000000000000000'));
    });

    test('smallest unit: 0.000000000000000001', () {
      expect(TokenAmount.parse('0.000000000000000001', 18)!.raw, BigInt.one);
    });

    test('leading dot and trailing dot are fine', () {
      expect(TokenAmount.parse('.5', 18), isNull); // no digit before the dot
      expect(TokenAmount.parse('5.', 18)!.raw, big('5000000000000000000'));
    });

    test('surrounding spaces are trimmed', () {
      expect(TokenAmount.parse('  2 ', 18)!.raw, big('2000000000000000000'));
    });

    test('zero parses to zero', () {
      expect(TokenAmount.parse('0', 18)!.isZero, isTrue);
      expect(TokenAmount.parse('0.0', 18)!.isZero, isTrue);
    });

    test('more decimals than the token has is rejected, not rounded', () {
      expect(TokenAmount.parse('0.0000000000000000001', 18), isNull);
    });

    test('rejects junk', () {
      for (final bad in [
        '',
        ' ',
        '-1',
        '+1',
        '1e5',
        '1,5',
        '1.5.2',
        '1 5',
        'abc',
        '0x10',
        '١٢٣', // non-ASCII digits
      ]) {
        expect(TokenAmount.parse(bad, 18), isNull, reason: 'input "$bad"');
      }
    });

    test('huge amounts do not overflow (BigInt)', () {
      final huge = TokenAmount.parse('123456789012345678901234567890', 18)!;
      expect(huge.raw, big('123456789012345678901234567890000000000000000000'));
    });
  });

  test('token with 6 decimals', () {
    expect(TokenAmount.parse('1.5', 6)!.raw, big('1500000'));
    expect(TokenAmount.parse('1.1234567', 6), isNull);
  });

  test('token with 0 decimals only takes whole numbers', () {
    expect(TokenAmount.parse('7', 0)!.raw, big('7'));
    expect(TokenAmount.parse('7.0', 0), isNull);
    expect(TokenAmount.parse('7.', 0)!.raw, big('7'));
  });

  group('format', () {
    test('trims trailing zeros', () {
      expect(TokenAmount(big('1500000000000000000'), 18).format(), '1.5');
      expect(TokenAmount(big('2000000000000000000'), 18).format(), '2');
    });

    test('truncates instead of rounding up', () {
      // 0.9999999 -> shows 0.999999, never 1
      expect(TokenAmount(big('999999900000000000'), 18).format(), '0.999999');
    });

    test('tiny non-zero amount shows 0 at 6 decimals but not with more', () {
      final one = TokenAmount(BigInt.one, 18);
      expect(one.format(), '0');
      expect(one.format(maxDecimals: 18), '0.000000000000000001');
    });

    test('parse then format round-trips', () {
      for (final text in ['0', '1', '12.34', '0.000001', '999999.123456']) {
        expect(TokenAmount.parse(text, 18)!.format(), text);
      }
    });
  });

  test('comparison', () {
    final a = TokenAmount(BigInt.from(5), 18);
    final b = TokenAmount(BigInt.from(3), 18);
    expect(a > b, isTrue);
    expect(b > a, isFalse);
    expect(a > a, isFalse);
  });
}
