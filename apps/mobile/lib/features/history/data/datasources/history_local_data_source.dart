import 'package:hive_ce/hive.dart';

import '../../../../core/chain/transaction_status.dart';
import '../../domain/entities/transaction_record.dart';

/// Persistent storage for [TransactionRecord]s. May throw on disk errors; the
/// repository maps them to Failures.
abstract interface class HistoryLocalDataSource {
  Future<void> put(TransactionRecord record);

  /// Records of [owner] (any order).
  Future<List<TransactionRecord>> recordsOf(String owner);

  Future<void> updateStatus(String hash, TransactionStatus status);

  Future<void> deleteAllOf(String owner);
}

/// Hive implementation. Each record is a plain map of strings and ints: no
/// generated adapters. Keyed by lower-cased transaction hash.
class HiveHistoryLocalDataSource implements HistoryLocalDataSource {
  const HiveHistoryLocalDataSource();

  static const boxName = 'history';

  Future<Box<Map<dynamic, dynamic>>> _box() async {
    if (Hive.isBoxOpen(boxName)) {
      return Hive.box<Map<dynamic, dynamic>>(boxName);
    }
    return Hive.openBox<Map<dynamic, dynamic>>(boxName);
  }

  static String _key(String hash) => hash.toLowerCase();

  @override
  Future<void> put(TransactionRecord record) async {
    final box = await _box();
    await box.put(_key(record.hash), toMap(record));
  }

  @override
  Future<List<TransactionRecord>> recordsOf(String owner) async {
    final box = await _box();
    final wanted = owner.toLowerCase();
    final records = <TransactionRecord>[];
    for (final raw in box.values) {
      final record = fromMap(raw);
      // A damaged entry is skipped, it must not break the whole list.
      if (record != null && record.owner.toLowerCase() == wanted) {
        records.add(record);
      }
    }
    return records;
  }

  @override
  Future<void> updateStatus(String hash, TransactionStatus status) async {
    final box = await _box();
    final raw = box.get(_key(hash));
    final record = raw == null ? null : fromMap(raw);
    if (record == null) return;
    await box.put(_key(hash), toMap(record.copyWith(status: status)));
  }

  @override
  Future<void> deleteAllOf(String owner) async {
    final box = await _box();
    final wanted = owner.toLowerCase();
    final keys = <dynamic>[
      for (final key in box.keys)
        if (fromMap(box.get(key))?.owner.toLowerCase() == wanted) key,
    ];
    await box.deleteAll(keys);
  }

  static Map<String, Object> toMap(TransactionRecord r) => {
    'owner': r.owner,
    'hash': r.hash,
    'type': r.type.name,
    'summary': r.summary,
    'status': r.status.name,
    'createdAt': r.createdAt.millisecondsSinceEpoch,
  };

  /// `null` for anything that is not a valid record.
  static TransactionRecord? fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return null;
    final owner = map['owner'];
    final hash = map['hash'];
    final summary = map['summary'];
    final createdAt = map['createdAt'];
    if (owner is! String ||
        hash is! String ||
        summary is! String ||
        createdAt is! int) {
      return null;
    }
    final type = TransactionType.values.asNameMap()[map['type']];
    final status = TransactionStatus.values.asNameMap()[map['status']];
    if (type == null || status == null) return null;
    return TransactionRecord(
      owner: owner,
      hash: hash,
      type: type,
      summary: summary,
      status: status,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt),
    );
  }
}
