import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/wallet_bloc.dart';
import '../bloc/wallet_event.dart';
import '../bloc/wallet_state.dart';
import '../utils/format.dart';

/// Shows wallet status and the connect / disconnect buttons.
/// No logic here: it dispatches events and renders state.
class WalletCard extends StatelessWidget {
  const WalletCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<WalletBloc, WalletState>(
      listenWhen: (_, current) => current is WalletError,
      listener: (context, state) {
        if (state is WalletError) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.failure.message)));
        }
      },
      builder: (context, state) {
        return SizedBox(
          width: double.infinity,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Wallet',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  ..._content(context, state),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _content(BuildContext context, WalletState state) {
    final bloc = context.read<WalletBloc>();
    return switch (state) {
      WalletInitial() => const [Text('Checking for a saved session…')],
      WalletConnecting() => const [
        Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Text('Waiting for your wallet…'),
          ],
        ),
      ],
      WalletConnected(:final session) => [
        _AddressRow(address: session.address),
        Text('Network: ${chainName(session.chainId)}'),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => bloc.add(const WalletDisconnectRequested()),
          child: const Text('Disconnect'),
        ),
      ],
      WalletWrongNetwork(:final session) => [
        _AddressRow(address: session.address),
        Text(
          'Wrong network: ${chainName(session.chainId)}. '
          'Switch your wallet to Sepolia.',
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => bloc.add(const WalletDisconnectRequested()),
          child: const Text('Disconnect'),
        ),
      ],
      WalletDisconnected() || WalletError() => [
        const Text('Not connected'),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => bloc.add(const WalletConnectRequested()),
          child: const Text('Connect wallet'),
        ),
      ],
    };
  }
}

/// Short address plus a button that copies the full address.
class _AddressRow extends StatelessWidget {
  const _AddressRow({required this.address});

  final String address;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          // Full address, wrapped onto two lines on narrow screens.
          child: Text(
            address,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontFamily: 'monospace'),
          ),
        ),
        IconButton(
          tooltip: 'Copy address',
          icon: const Icon(Icons.copy, size: 18),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: address));
            if (!context.mounted) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(const SnackBar(content: Text('Address copied')));
          },
        ),
      ],
    );
  }
}
