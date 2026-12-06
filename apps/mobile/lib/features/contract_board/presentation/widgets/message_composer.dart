import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../wallet/presentation/bloc/wallet_bloc.dart';
import '../../../wallet/presentation/bloc/wallet_state.dart';
import '../../domain/usecases/post_message.dart';
import '../bloc/board_bloc.dart';
import '../bloc/board_event.dart';
import '../bloc/board_state.dart';

/// Text box + Post button. Only UI state (the text) lives here; sending goes
/// through [BoardBloc].
class MessageComposer extends StatefulWidget {
  const MessageComposer({super.key, required this.enabled});

  /// False when no wallet is connected on the right network.
  final bool enabled;

  @override
  State<MessageComposer> createState() => _MessageComposerState();
}

class _MessageComposerState extends State<MessageComposer> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int get _bytes => utf8.encode(_controller.text.trim()).length;

  void _submit(BuildContext context) {
    final wallet = context.read<WalletBloc>().state;
    if (wallet is! WalletConnected) return;
    context.read<BoardBloc>().add(
      BoardMessageSubmitted(_controller.text, from: wallet.session.address),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BoardBloc, BoardState>(
      listenWhen: (a, b) => a.postStatus != b.postStatus,
      // Clear the box only after the post went through.
      listener: (context, state) {
        if (state.postStatus == PostStatus.success) _controller.clear();
      },
      builder: (context, state) {
        final busy = state.isPosting;
        final tooLong = _bytes > PostMessage.maxBytes;
        final canSend = widget.enabled && !busy && _bytes > 0 && !tooLong;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!widget.enabled)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text('Connect your wallet on Sepolia to post.'),
                  ),
                if (busy)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      state.postStatus == PostStatus.awaitingWallet
                          ? 'Approve the transaction in your wallet…'
                          : 'Waiting for confirmation…',
                    ),
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        enabled: widget.enabled && !busy,
                        minLines: 1,
                        maxLines: 4,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Write a message',
                          // The limit is in bytes, not characters: emoji
                          // use 4 bytes each.
                          counterText: '$_bytes / ${PostMessage.maxBytes}',
                          errorText: tooLong ? 'Too long' : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: FilledButton(
                        onPressed: canSend ? () => _submit(context) : null,
                        child: busy
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Post'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
