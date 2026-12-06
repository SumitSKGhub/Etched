import 'dart:io';

import 'package:etched/core/chain/transaction_status.dart';
import 'package:etched/features/history/data/datasources/history_local_data_source.dart';
import 'package:etched/features/history/domain/entities/transaction_record.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

const alice = '0xfB6916095ca1df60bB79Ce92cE3Ea74c37c5d359';
const bob = '0x5aAeb6053F3E94C9b9A09f33669435E7Ef1BeAed';

TransactionRecord record(
  String hash, {
  String owner = alice,
  TransactionStatus status = TransactionStatus.pending,
  int at = 1000,
}) => TransactionRecord(
  owner: owner,
  hash: hash,
  type: TransactionType.tokenTransfer,
  summary: 'Sent 1 ETCH',
  status: status,
  createdAt: DateTime.fromMillisecondsSinceEpoch(at),
);

void main() {
  late Directory dir;
  const source = HiveHistoryLocalDataSource();

  setUp(() {
    dir = Directory.systemTemp.createTempSync('etched_hive_test');
    Hive.init(dir.path);
  });

  tearDown(() async {
    await Hive.close();
    dir.deleteSync(recursive: true);
  });

  test('saved record comes back unchanged', () async {
    await source.put(record('0xaaa'));

    expect(await source.recordsOf(alice), [record('0xaaa')]);
  });

  test('records are kept per address (case-insensitive)', () async {
    await source.put(record('0xaaa'));
    await source.put(record('0xbbb', owner: bob));

    expect((await source.recordsOf(alice)).map((r) => r.hash), ['0xaaa']);
    expect((await source.recordsOf(alice.toLowerCase())).length, 1);
    expect((await source.recordsOf(bob)).map((r) => r.hash), ['0xbbb']);
  });

  test('putting the same hash again replaces the record', () async {
    await source.put(record('0xAAA'));
    await source.put(record('0xaaa', status: TransactionStatus.confirmed));

    final records = await source.recordsOf(alice);
    expect(records.length, 1);
    expect(records.single.status, TransactionStatus.confirmed);
  });

  test('updateStatus changes only the status', () async {
    await source.put(record('0xaaa', at: 5));

    await source.updateStatus('0xAAA', TransactionStatus.failed);

    final r = (await source.recordsOf(alice)).single;
    expect(r.status, TransactionStatus.failed);
    expect(r.summary, 'Sent 1 ETCH');
    expect(r.createdAt, DateTime.fromMillisecondsSinceEpoch(5));
  });

  test('updateStatus on an unknown hash does nothing', () async {
    await source.updateStatus('0xnope', TransactionStatus.confirmed);

    expect(await source.recordsOf(alice), isEmpty);
  });

  test('deleteAllOf removes only that address', () async {
    await source.put(record('0xaaa'));
    await source.put(record('0xbbb', owner: bob));

    await source.deleteAllOf(alice);

    expect(await source.recordsOf(alice), isEmpty);
    expect((await source.recordsOf(bob)).length, 1);
  });

  test('survives closing and reopening the box (real persistence)', () async {
    await source.put(record('0xaaa'));
    await Hive.close();
    Hive.init(dir.path);

    expect((await source.recordsOf(alice)).single.hash, '0xaaa');
  });

  test('a damaged entry is skipped, the rest still loads', () async {
    await source.put(record('0xaaa'));
    final box = await Hive.openBox<Map<dynamic, dynamic>>(
      HiveHistoryLocalDataSource.boxName,
    );
    await box.put('broken', {'owner': alice, 'hash': 1});
    await box.put('wrongtype', {
      'owner': alice,
      'hash': '0xccc',
      'type': 'nonsense',
      'summary': 's',
      'status': 'pending',
      'createdAt': 1,
    });

    expect((await source.recordsOf(alice)).map((r) => r.hash), ['0xaaa']);
  });
}
