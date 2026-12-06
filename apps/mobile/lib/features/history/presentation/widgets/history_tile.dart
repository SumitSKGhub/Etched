import 'package:flutter/material.dart';

import '../../../../core/chain/transaction_status.dart';
import '../../domain/entities/transaction_record.dart';

/// One row of the history list.
class HistoryTile extends StatelessWidget {
  const HistoryTile({super.key, required this.record, required this.onTap});

  final TransactionRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(switch (record.type) {
        TransactionType.tokenTransfer => Icons.send_outlined,
        TransactionType.boardPost => Icons.forum_outlined,
      }),
      title: Text(record.summary, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(formatTimestamp(record.createdAt)),
      trailing: _StatusChip(status: record.status),
      onTap: onTap,
    );
  }
}

/// `2026-12-06 14:05`, local time.
String formatTimestamp(DateTime time) {
  final t = time.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}';
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final TransactionStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (label, color) = switch (status) {
      TransactionStatus.pending => ('Pending', scheme.tertiary),
      TransactionStatus.confirmed => ('Confirmed', scheme.primary),
      TransactionStatus.failed => ('Failed', scheme.error),
    };
    return Text(
      label,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color),
    );
  }
}
