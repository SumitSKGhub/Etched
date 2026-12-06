import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/token_balance_bloc.dart';
import '../bloc/token_balance_event.dart';
import '../bloc/token_balance_state.dart';

/// Token balance with a Send button. [onSend] receives the loaded balance.
class TokenBalanceCard extends StatelessWidget {
  const TokenBalanceCard({
    super.key,
    required this.address,
    required this.onSend,
    this.sendEnabled = true,
  });

  final String address;
  final void Function(TokenBalanceLoaded loaded) onSend;

  /// False when sending is switched off remotely (feature flag).
  final bool sendEnabled;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: BlocBuilder<TokenBalanceBloc, TokenBalanceState>(
          builder: (context, state) {
            final theme = Theme.of(context);
            return switch (state) {
              TokenBalanceInitial() || TokenBalanceLoading() => const Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Text('Loading token balance…'),
                ],
              ),
              TokenBalanceError(:final failure) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    failure.message,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () => context.read<TokenBalanceBloc>().add(
                      TokenBalanceRequested(address),
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
              TokenBalanceLoaded(:final balance) => Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Token', style: theme.textTheme.labelMedium),
                        const SizedBox(height: 4),
                        Text(
                          '${balance.amount.format()} ${balance.info.symbol}',
                          style: theme.textTheme.headlineSmall,
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: balance.amount.isZero || !sendEnabled
                        ? null
                        : () => onSend(TokenBalanceLoaded(balance)),
                    child: const Text('Send'),
                  ),
                ],
              ),
            };
          },
        ),
      ),
    );
  }
}
