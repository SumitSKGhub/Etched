import 'package:etched/core/chain/confirmation_poller.dart';
import 'package:etched/core/chain/transaction_status.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/core/result/result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const poller = ConfirmationPoller(
    pollInterval: Duration(milliseconds: 1),
    timeout: Duration(milliseconds: 50),
  );

  Failure map(Object e) => const UnknownFailure('boom');

  test('polls until the receipt appears', () async {
    var calls = 0;
    final result = await poller.wait(
      '0xh',
      fetchStatus: (_) async =>
          ++calls < 3 ? null : TransactionStatus.confirmed,
      mapError: map,
    );

    expect(
      (result as Ok<TransactionStatus>).value,
      TransactionStatus.confirmed,
    );
    expect(calls, 3);
  });

  test('a reverted transaction is reported as failed, not an error', () async {
    final result = await poller.wait(
      '0xh',
      fetchStatus: (_) async => TransactionStatus.failed,
      mapError: map,
    );

    expect((result as Ok<TransactionStatus>).value, TransactionStatus.failed);
  });

  test('times out when never mined', () async {
    final result = await poller.wait(
      '0xh',
      fetchStatus: (_) async => null,
      mapError: map,
    );

    expect(
      (result as Err<TransactionStatus>).failure,
      const NetworkFailure('Confirmation timed out'),
    );
  });

  test('survives one failed poll', () async {
    var calls = 0;
    final result = await poller.wait(
      '0xh',
      fetchStatus: (_) async {
        if (++calls == 1) throw Exception('blip');
        return TransactionStatus.confirmed;
      },
      mapError: map,
    );

    expect(result, isA<Ok<TransactionStatus>>());
  });

  test('keeps failing until the deadline: mapped error is returned', () async {
    final result = await poller.wait(
      '0xh',
      fetchStatus: (_) async => throw Exception('down'),
      mapError: map,
    );

    expect(
      (result as Err<TransactionStatus>).failure,
      const UnknownFailure('boom'),
    );
  });
}
