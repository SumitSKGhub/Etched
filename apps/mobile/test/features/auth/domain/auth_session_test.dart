import 'package:etched/features/auth/domain/entities/auth_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const session = AuthSession(address: '0xAbCd', token: 'secret-jwt');

  test('belongsTo ignores checksum casing', () {
    expect(session.belongsTo('0xabcd'), isTrue);
    expect(session.belongsTo('0xABCD'), isTrue);
    expect(session.belongsTo('0x1234'), isFalse);
  });

  test('toString never prints the token', () {
    expect(session.toString(), isNot(contains('secret-jwt')));
  });
}
