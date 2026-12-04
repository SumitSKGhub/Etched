import 'package:etched/features/wallet/presentation/utils/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shortAddress keeps first 6 and last 4 characters', () {
    expect(
      shortAddress('0xbe67Ff625Fe6319d17ed12D6Dc39eE3b7aB7D7a5'),
      '0xbe67…D7a5',
    );
  });

  test('shortAddress leaves short strings alone', () {
    expect(shortAddress('0xabc'), '0xabc');
  });

  test('chainName knows Sepolia and falls back for unknown chains', () {
    expect(chainName(11155111), 'Sepolia');
    expect(chainName(137), 'Chain 137');
  });
}
