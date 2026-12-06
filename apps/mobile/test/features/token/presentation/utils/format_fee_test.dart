import 'package:etched/features/token/domain/entities/eth_balance.dart';
import 'package:etched/features/token/presentation/utils/format_fee.dart';
import 'package:etched/features/token/presentation/utils/explorer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatFee', () {
    test('normal fee', () {
      // 0.000123 ETH
      expect(
        formatFee(EthBalance(BigInt.parse('123000000000000'))),
        '0.000123 ETH',
      );
    });

    test('tiny fee is not shown as 0', () {
      expect(formatFee(EthBalance(BigInt.from(21000))), '< 0.000000001 ETH');
    });

    test('zero', () {
      expect(formatFee(EthBalance(BigInt.zero)), '0 ETH');
    });
  });

  test('explorer link points to the Sepolia transaction page', () {
    expect(
      sepoliaTxUri('0xabc').toString(),
      'https://sepolia.etherscan.io/tx/0xabc',
    );
  });
}
