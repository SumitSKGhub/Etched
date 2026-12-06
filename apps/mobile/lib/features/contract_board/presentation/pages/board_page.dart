import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/service_locator.dart';
import '../../../wallet/presentation/bloc/wallet_bloc.dart';
import '../../../wallet/presentation/bloc/wallet_state.dart';
import '../bloc/board_bloc.dart';
import '../bloc/board_event.dart';
import '../bloc/board_state.dart';
import '../widgets/message_composer.dart';
import '../widgets/message_tile.dart';

class BoardPage extends StatelessWidget {
  const BoardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<BoardBloc>(
      create: (_) => sl<BoardBloc>()..add(const BoardRefreshed()),
      child: const _BoardView(),
    );
  }
}

class _BoardView extends StatelessWidget {
  const _BoardView();

  @override
  Widget build(BuildContext context) {
    // Posting needs a wallet on the right network; reading does not.
    final canPost = context.select<WalletBloc, bool>(
      (bloc) => bloc.state is WalletConnected,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Message board')),
      body: BlocListener<BoardBloc, BoardState>(
        listenWhen: (a, b) => a.postStatus != b.postStatus,
        listener: _onPostStatusChanged,
        child: Column(
          children: [
            Expanded(
              child: BlocBuilder<BoardBloc, BoardState>(
                builder: (context, state) => _MessageList(state: state),
              ),
            ),
            MessageComposer(enabled: canPost),
          ],
        ),
      ),
    );
  }

  void _onPostStatusChanged(BuildContext context, BoardState state) {
    final messenger = ScaffoldMessenger.of(context);
    switch (state.postStatus) {
      case PostStatus.success:
        messenger.showSnackBar(const SnackBar(content: Text('Message posted')));
        context.read<BoardBloc>().add(const BoardPostAcknowledged());
      case PostStatus.failed:
        messenger.showSnackBar(
          SnackBar(content: Text(state.postFailure?.message ?? 'Post failed')),
        );
        context.read<BoardBloc>().add(const BoardPostAcknowledged());
      case PostStatus.idle:
      case PostStatus.awaitingWallet:
      case PostStatus.confirming:
        break;
    }
  }
}

class _MessageList extends StatelessWidget {
  const _MessageList({required this.state});

  final BoardState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<BoardBloc>();

    Widget body;
    if (state.messages.isEmpty && state.isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (state.messages.isEmpty && state.loadFailure != null) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(state.loadFailure!.message),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => bloc.add(const BoardRefreshed()),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    } else if (state.messages.isEmpty) {
      body = const Center(child: Text('No messages yet. Be the first.'));
    } else {
      body = ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: state.messages.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (_, i) => MessageTile(message: state.messages[i]),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        bloc.add(const BoardRefreshed());
        await bloc.stream.firstWhere((s) => !s.isLoading);
      },
      // A scrollable child is required for pull-to-refresh; wrap non-list
      // bodies so empty/error states can still be pulled.
      child: state.messages.isEmpty
          ? LayoutBuilder(
              builder: (context, c) => SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(height: c.maxHeight, child: body),
              ),
            )
          : body,
    );
  }
}
