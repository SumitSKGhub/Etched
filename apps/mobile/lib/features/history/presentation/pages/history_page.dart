import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/chain/explorer.dart';
import '../../../../core/di/service_locator.dart';
import '../bloc/history_bloc.dart';
import '../bloc/history_event.dart';
import '../bloc/history_state.dart';
import '../widgets/history_tile.dart';

/// Transactions this app sent from [owner], saved on the device. Works
/// offline; pending ones are re-checked on open and on pull-to-refresh.
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key, required this.owner});

  final String owner;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<HistoryBloc>(
      create: (_) => sl<HistoryBloc>()..add(HistoryLoadRequested(owner)),
      child: _HistoryView(owner: owner),
    );
  }
}

class _HistoryView extends StatelessWidget {
  const _HistoryView({required this.owner});

  final String owner;

  Future<void> _confirmClear(BuildContext context) async {
    final bloc = context.read<HistoryBloc>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear history?'),
        content: const Text(
          'This removes the list from this device only. '
          'The transactions stay on the blockchain.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok == true) bloc.add(HistoryClearRequested(owner));
  }

  @override
  Widget build(BuildContext context) {
    final hasRecords = context.select<HistoryBloc, bool>(
      (b) => b.state.records.isNotEmpty,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        actions: [
          if (hasRecords)
            IconButton(
              tooltip: 'Clear history',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmClear(context),
            ),
        ],
      ),
      body: BlocBuilder<HistoryBloc, HistoryState>(
        builder: (context, state) {
          if (!state.hasLoaded) {
            return const Center(child: CircularProgressIndicator());
          }
          return RefreshIndicator(
            onRefresh: () async {
              final bloc = context.read<HistoryBloc>()
                ..add(HistoryLoadRequested(owner));
              await bloc.stream.firstWhere((s) => !s.isRefreshing);
            },
            child: _List(state: state),
          );
        },
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.state});

  final HistoryState state;

  @override
  Widget build(BuildContext context) {
    final failure = state.failure;
    return ListView(
      // Always scrollable so pull-to-refresh works on short content.
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        if (state.isRefreshing) const LinearProgressIndicator(),
        if (failure != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              '${failure.message} Showing saved history.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (state.records.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text('No transactions yet.')),
          )
        else
          for (final record in state.records)
            HistoryTile(
              record: record,
              onTap: () => launchUrl(
                sepoliaTxUri(record.hash),
                mode: LaunchMode.externalApplication,
              ),
            ),
      ],
    );
  }
}
