import 'package:flutter/material.dart';

import '../../domain/entities/token_balance.dart';

class SendFormView extends StatelessWidget {
  const SendFormView({
    super.key,
    required this.balance,
    required this.recipient,
    required this.amount,
    required this.busy,
    required this.onReview,
    this.error,
  });

  final TokenBalance balance;
  final TextEditingController recipient;
  final TextEditingController amount;
  final bool busy;
  final String? error;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final symbol = balance.info.symbol;
    return ListView(
      children: [
        Text(
          'Balance: ${balance.amount.format()} $symbol',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: recipient,
          enabled: !busy,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(
            labelText: 'Recipient address',
            hintText: '0x…',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: amount,
          enabled: !busy,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Amount ($symbol)',
            border: const OutlineInputBorder(),
            // suffixIcon, not suffix: `suffix` is hidden until the field has
            // focus or text, and Max must always be visible.
            suffixIcon: TextButton(
              onPressed: busy
                  ? null
                  : () => amount.text = balance.amount.format(
                      maxDecimals: balance.info.decimals,
                    ),
              child: const Text('Max'),
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 12),
          Text(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 24),
        FilledButton(
          onPressed: busy ? null : onReview,
          child: busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Review'),
        ),
      ],
    );
  }
}
