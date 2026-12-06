import 'package:etched/core/error/failure.dart';
import 'package:etched/core/result/result.dart';
import 'package:etched/core/security/biometric_gate.dart';
import 'package:etched/core/security/send_guard.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockGate extends Mock implements BiometricGate {}

void main() {
  late MockGate gate;

  setUp(() => gate = MockGate());

  void stub(GateResult result) =>
      when(() => gate.authenticate(any())).thenAnswer((_) async => result);

  test('approved -> Ok and the reason is shown to the user', () async {
    stub(GateResult.approved);

    final result = await SendGuard(
      gate: gate,
      isEnabled: () => true,
    ).confirm('why');

    expect(result, isA<Ok<void>>());
    verify(() => gate.authenticate('why')).called(1);
  });

  test('denied -> AuthFailure', () async {
    stub(GateResult.denied);

    final result = await SendGuard(
      gate: gate,
      isEnabled: () => true,
    ).confirm('why');

    expect(result, isA<Err<void>>());
    expect((result as Err<void>).failure, isA<AuthFailure>());
  });

  test('no screen lock -> AuthFailure that says how to fix it', () async {
    stub(GateResult.unavailable);

    final result = await SendGuard(
      gate: gate,
      isEnabled: () => true,
    ).confirm('why');

    expect((result as Err<void>).failure.message, contains('screen lock'));
  });

  test('flag off -> Ok and the prompt is never shown', () async {
    final result = await SendGuard(
      gate: gate,
      isEnabled: () => false,
    ).confirm('why');

    expect(result, isA<Ok<void>>());
    verifyNever(() => gate.authenticate(any()));
  });
}
