import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/service_locator.dart';
import '../../domain/entities/token_balance.dart';
import '../bloc/send_token_bloc.dart';
import '../bloc/send_token_event.dart';
import '../bloc/send_token_state.dart';
import '../widgets/send_confirm_view.dart';
import '../widgets/send_form_view.dart';
import '../widgets/send_status_view.dart';

/// What the Send screen needs from the screen that opened it.
class SendArgs {
  const SendArgs({required this.address, required this.balance});

  final String address;
  final TokenBalance balance;
}

class SendPage extends StatelessWidget {
  const SendPage({super.key, required this.args});

  final SendArgs args;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SendTokenBloc>(
      create: (_) => sl<SendTokenBloc>(),
      child: _SendView(args: args),
    );
  }
}

class _SendView extends StatefulWidget {
  const _SendView({required this.args});

  final SendArgs args;

  @override
  State<_SendView> createState() => _SendViewState();
}

class _SendViewState extends State<_SendView> {
  // The text lives here, not in the form widget, so it survives switching to
  // the confirm screen and back.
  final _recipient = TextEditingController();
  final _amount = TextEditingController();

  @override
  void dispose() {
    _recipient.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _review() => context.read<SendTokenBloc>().add(
    SendReviewRequested(
      from: widget.args.address,
      recipient: _recipient.text,
      amountText: _amount.text,
      balance: widget.args.balance,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SendTokenBloc, SendTokenState>(
      builder: (context, state) {
        final inFlight = state is SendAwaitingWallet || state is SendConfirming;
        // Reload balances after a success, and also after a failure that has
        // a hash (e.g. a timeout): that transfer may still have gone through.
        final reload =
            state is SendSucceeded ||
            (state is SendFailed && state.transactionHash != null);
        return PopScope(
          // No leaving while a transfer is in flight.
          canPop: !inFlight,
          child: Scaffold(
            appBar: AppBar(
              title: Text('Send ${widget.args.balance.info.symbol}'),
              automaticallyImplyLeading: !inFlight,
            ),
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: switch (state) {
                SendInitial() ||
                SendPreparing() ||
                SendPrepareFailed() => SendFormView(
                  balance: widget.args.balance,
                  recipient: _recipient,
                  amount: _amount,
                  busy: state is SendPreparing,
                  error: state is SendPrepareFailed
                      ? state.failure.message
                      : null,
                  onReview: _review,
                ),
                SendReady(:final draft) => SendConfirmView(
                  draft: draft,
                  onConfirm: () =>
                      context.read<SendTokenBloc>().add(const SendConfirmed()),
                  onEdit: () => context.read<SendTokenBloc>().add(
                    const SendEditRequested(),
                  ),
                ),
                _ => SendStatusView(
                  state: state,
                  onBack: () => context.read<SendTokenBloc>().add(
                    const SendEditRequested(),
                  ),
                  // true tells Home to reload balances.
                  onDone: () => context.pop(reload),
                ),
              },
            ),
          ),
        );
      },
    );
  }
}
