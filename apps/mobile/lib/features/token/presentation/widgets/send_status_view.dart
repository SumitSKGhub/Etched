import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../bloc/send_token_state.dart';
import '../../../../core/chain/explorer.dart';

/// Progress and outcome: waiting for the wallet, waiting for the network,
/// success or failure.
class SendStatusView extends StatelessWidget {
  const SendStatusView({
    super.key,
    required this.state,
    required this.onBack,
    required this.onDone,
  });

  final SendTokenState state;
  final VoidCallback onBack;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = state;

    final (
      IconData? icon,
      Color? color,
      String title,
      String? detail,
    ) = switch (s) {
      SendAwaitingWallet() => (
        null,
        null,
        'Waiting for your wallet',
        'Approve the transaction in your wallet app.',
      ),
      SendConfirming() => (
        null,
        null,
        'Pending',
        'Sent. Waiting for the network to confirm…',
      ),
      SendSucceeded(:final draft) => (
        Icons.check_circle_outline,
        Colors.green,
        'Confirmed',
        'Sent ${draft.amount.format(maxDecimals: draft.amount.decimals)} '
            '${draft.symbol}.',
      ),
      SendFailed(:final failure) => (
        Icons.error_outline,
        theme.colorScheme.error,
        'Not sent',
        failure.message,
      ),
      _ => (null, null, '', null),
    };

    final hash = switch (s) {
      SendConfirming(:final transactionHash) => transactionHash,
      SendSucceeded(:final transactionHash) => transactionHash,
      SendFailed(:final transactionHash) => transactionHash,
      _ => null,
    };
    final inFlight = s is SendAwaitingWallet || s is SendConfirming;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: icon == null
              ? const SizedBox(
                  width: 48,
                  height: 48,
                  child: CircularProgressIndicator(),
                )
              : Icon(icon, size: 64, color: color),
        ),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        if (detail != null) ...[
          const SizedBox(height: 8),
          Text(detail, textAlign: TextAlign.center),
        ],
        if (hash != null) ...[
          const SizedBox(height: 16),
          SelectableText(
            hash,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
          ),
          TextButton(
            onPressed: () => launchUrl(
              sepoliaTxUri(hash),
              mode: LaunchMode.externalApplication,
            ),
            child: const Text('View on Etherscan'),
          ),
          TextButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: hash)),
            child: const Text('Copy transaction hash'),
          ),
        ],
        const SizedBox(height: 16),
        if (s is SendSucceeded)
          FilledButton(onPressed: onDone, child: const Text('Done')),
        if (s is SendFailed) ...[
          FilledButton(onPressed: onBack, child: const Text('Back')),
          // The transfer may still have gone through (e.g. a timeout).
          if (hash != null)
            TextButton(onPressed: onDone, child: const Text('Close')),
        ],
        if (inFlight) const SizedBox.shrink(),
      ],
    );
  }
}
