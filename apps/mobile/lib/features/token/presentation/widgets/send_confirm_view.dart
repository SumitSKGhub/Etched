import 'package:flutter/material.dart';

import '../../domain/entities/transfer_draft.dart';
import '../utils/format_fee.dart';

/// Shows exactly what will be sent. The full recipient address is displayed
/// on purpose so the user can check every character.
class SendConfirmView extends StatelessWidget {
  const SendConfirmView({
    super.key,
    required this.draft,
    required this.onConfirm,
    required this.onEdit,
  });

  final TransferDraft draft;
  final VoidCallback onConfirm;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      children: [
        Text('Review transfer', style: theme.textTheme.titleLarge),
        const SizedBox(height: 16),
        _Row(
          label: 'Amount',
          value:
              '${draft.amount.format(maxDecimals: draft.amount.decimals)} '
              '${draft.symbol}',
        ),
        _Row(label: 'To', value: draft.recipient, monospace: true),
        _Row(label: 'Estimated fee', value: formatFee(draft.estimatedFee)),
        const SizedBox(height: 8),
        Text(
          'Sepolia test network. The fee is an estimate and is paid in ETH.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: onConfirm,
          child: const Text('Confirm and send'),
        ),
        TextButton(onPressed: onEdit, child: const Text('Edit')),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.value,
    this.monospace = false,
  });

  final String label;
  final String value;
  final bool monospace;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelMedium),
          const SizedBox(height: 2),
          SelectableText(
            value,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontFamily: monospace ? 'monospace' : null,
            ),
          ),
        ],
      ),
    );
  }
}
