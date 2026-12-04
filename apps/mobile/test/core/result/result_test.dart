import 'package:etched/core/error/failure.dart';
import 'package:etched/core/result/result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Result.when', () {
    test('Ok calls the ok branch with the value', () {
      const Result<int> result = Ok(42);

      final out = result.when(ok: (v) => 'ok:$v', err: (f) => 'err');

      expect(out, 'ok:42');
    });

    test('Err calls the err branch with the failure', () {
      const Result<int> result = Err(ChainFailure('reverted'));

      final out = result.when(ok: (v) => 'ok', err: (f) => f.message);

      expect(out, 'reverted');
    });
  });
}
