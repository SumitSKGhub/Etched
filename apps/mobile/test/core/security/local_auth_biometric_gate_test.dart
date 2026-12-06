import 'package:etched/core/security/biometric_gate.dart';
import 'package:etched/core/security/local_auth_biometric_gate.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mocktail/mocktail.dart';

class MockLocalAuth extends Mock implements LocalAuthentication {}

void main() {
  late MockLocalAuth auth;
  late LocalAuthBiometricGate gate;

  setUp(() {
    auth = MockLocalAuth();
    gate = LocalAuthBiometricGate(auth: auth);
  });

  void stubReturns(bool value) => when(
    () => auth.authenticate(localizedReason: any(named: 'localizedReason')),
  ).thenAnswer((_) async => value);

  void stubThrows(Object error) => when(
    () => auth.authenticate(localizedReason: any(named: 'localizedReason')),
  ).thenThrow(error);

  test('true -> approved', () async {
    stubReturns(true);
    expect(await gate.authenticate('r'), GateResult.approved);
  });

  test('false -> denied', () async {
    stubReturns(false);
    expect(await gate.authenticate('r'), GateResult.denied);
  });

  test('user cancels -> denied', () async {
    stubThrows(
      const LocalAuthException(code: LocalAuthExceptionCode.userCanceled),
    );
    expect(await gate.authenticate('r'), GateResult.denied);
  });

  test('no screen lock set -> unavailable', () async {
    stubThrows(
      const LocalAuthException(code: LocalAuthExceptionCode.noCredentialsSet),
    );
    expect(await gate.authenticate('r'), GateResult.unavailable);
  });

  test('unexpected error fails closed -> denied', () async {
    stubThrows(StateError('boom'));
    expect(await gate.authenticate('r'), GateResult.denied);
  });
}
