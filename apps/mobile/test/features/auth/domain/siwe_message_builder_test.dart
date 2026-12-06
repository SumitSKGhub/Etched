import 'package:etched/features/auth/domain/siwe_message_builder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const builder = SiweMessageBuilder(
    domain: 'localhost',
    uri: 'http://localhost:3000',
  );
  final issued = DateTime.utc(2026, 12, 6, 12);

  String build() => builder.build(
    address: '0xD0c3D1FaCCa4Aed6B0000000000000000000Aed6B',
    chainId: 11155111,
    nonce: 'abc12345',
    issuedAt: issued,
  );

  test('first line names the domain, second line is the address', () {
    final lines = build().split('\n');
    expect(
      lines[0],
      'localhost wants you to sign in with your Ethereum account:',
    );
    expect(lines[1], '0xD0c3D1FaCCa4Aed6B0000000000000000000Aed6B');
  });

  test('has the exact EIP-4361 layout, line by line', () {
    expect(build().split('\n'), [
      'localhost wants you to sign in with your Ethereum account:',
      '0xD0c3D1FaCCa4Aed6B0000000000000000000Aed6B',
      '',
      'Sign in to Etched. This request costs no gas.',
      '',
      'URI: http://localhost:3000',
      'Version: 1',
      'Chain ID: 11155111',
      'Nonce: abc12345',
      'Issued At: 2026-12-06T12:00:00.000Z',
      'Expiration Time: 2026-12-06T12:05:00.000Z',
    ]);
  });

  test('chain id, nonce and URI come from the inputs', () {
    final message = builder.build(
      address: '0xD0c3D1FaCCa4Aed6B0000000000000000000Aed6B',
      chainId: 1337,
      nonce: 'zzz99999',
      issuedAt: issued,
    );

    expect(message, contains('Chain ID: 1337'));
    expect(message, contains('Nonce: zzz99999'));
    expect(message, contains('URI: http://localhost:3000'));
  });

  test('timestamps are UTC with milliseconds and a trailing Z', () {
    final message = build();

    expect(message, contains('Issued At: 2026-12-06T12:00:00.000Z'));
    expect(message, contains('Expiration Time: 2026-12-06T12:05:00.000Z'));
  });

  test('expiration defaults to 5 minutes after issuance', () {
    final expiry = DateTime.parse(
      build()
          .split('\n')
          .firstWhere((l) => l.startsWith('Expiration Time: '))
          .substring('Expiration Time: '.length),
    );

    expect(expiry.difference(issued), const Duration(minutes: 5));
  });

  test('custom validFor moves the expiration', () {
    final message = builder.build(
      address: '0xD0c3D1FaCCa4Aed6B0000000000000000000Aed6B',
      chainId: 11155111,
      nonce: 'abc12345',
      issuedAt: issued,
      validFor: const Duration(hours: 1),
    );

    expect(message, contains('Expiration Time: 2026-12-06T13:00:00.000Z'));
  });

  test('a local-time issuedAt is still written in UTC', () {
    // Same instant as `issued`, expressed in local time.
    final local = issued.toLocal();

    final message = builder.build(
      address: '0xD0c3D1FaCCa4Aed6B0000000000000000000Aed6B',
      chainId: 11155111,
      nonce: 'abc12345',
      issuedAt: local,
    );

    expect(message, contains('Issued At: 2026-12-06T12:00:00.000Z'));
    expect(message, contains('Expiration Time: 2026-12-06T12:05:00.000Z'));
  });

  test('a custom statement replaces the default line', () {
    const custom = SiweMessageBuilder(
      domain: 'localhost',
      uri: 'http://localhost:3000',
      statement: 'Hello there',
    );

    final message = custom.build(
      address: '0xD0c3D1FaCCa4Aed6B0000000000000000000Aed6B',
      chainId: 11155111,
      nonce: 'abc12345',
      issuedAt: issued,
    );

    expect(message.split('\n')[3], 'Hello there');
  });
}
