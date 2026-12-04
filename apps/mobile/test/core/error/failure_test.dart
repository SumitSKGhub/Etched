import 'package:etched/core/error/failure.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Failure equality', () {
    test('same type and message are equal', () {
      expect(const NetworkFailure('offline'), const NetworkFailure('offline'));
    });

    test('same type, different message are not equal', () {
      expect(
        const NetworkFailure('offline') == const NetworkFailure('timeout'),
        isFalse,
      );
    });

    test('different type, same message are not equal', () {
      expect(const NetworkFailure('x') == const WalletFailure('x'), isFalse);
    });
  });
}
