import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/balance_bloc.dart';
import '../bloc/balance_event.dart';
import '../bloc/balance_state.dart';

/// Native SepoliaETH balance for [address]. Dispatches events, renders state.
class BalanceCard extends StatelessWidget {
  const BalanceCard({required this.address, super.key});

  final String address;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Balance', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              BlocBuilder<BalanceBloc, BalanceState>(
                builder: (context, state) => _content(context, state),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, BalanceState state) {
    return switch (state) {
      BalanceInitial() || BalanceLoading() => const Row(
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 12),
          Text('Loading balance…'),
        ],
      ),
      BalanceLoaded(:final balance) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${balance.toEthString()} SepoliaETH',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const Text('Sepolia testnet · chain 11155111'),
          if (balance.isZero) ...[
            const SizedBox(height: 8),
            const Text('No test ETH yet. Get some from a Sepolia faucet.'),
          ],
        ],
      ),
      BalanceError(:final failure) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            failure.message,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () =>
                context.read<BalanceBloc>().add(BalanceRequested(address)),
            child: const Text('Retry'),
          ),
        ],
      ),
    };
  }
}
