import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/config/app_config.dart';
import '../core/di/service_locator.dart';
import 'router.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/auth/presentation/bloc/auth_event.dart';
import '../features/auth/presentation/widgets/auth_card.dart';
import '../features/token/presentation/bloc/balance_bloc.dart';
import '../features/token/presentation/bloc/balance_event.dart';
import '../features/token/presentation/bloc/balance_state.dart';
import '../features/token/presentation/widgets/balance_card.dart';
import '../features/wallet/presentation/bloc/wallet_bloc.dart';
import '../features/wallet/presentation/bloc/wallet_state.dart';
import '../features/wallet/presentation/widgets/wallet_card.dart';

/// Landing screen. Feature cards get added here as features are built.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final config = sl<AppConfig>();
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create: (_) => sl<AuthBloc>()..add(const AuthStarted()),
        ),
        BlocProvider<BalanceBloc>(create: _createBalanceBloc),
      ],
      child: Scaffold(
        appBar: AppBar(title: Text(config.appName)),
        body: const _HomeBody(),
      ),
    );
  }

  BalanceBloc _createBalanceBloc(BuildContext context) {
    final bloc = sl<BalanceBloc>();
    // The wallet listener below only reacts to *changes*. If the wallet is
    // already connected when this screen is built, load right away.
    final wallet = context.read<WalletBloc>().state;
    if (wallet is WalletConnected) {
      bloc.add(BalanceRequested(wallet.session.address));
    }
    return bloc;
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody();

  @override
  Widget build(BuildContext context) {
    // Wallet -> balance wiring lives here, in the screen that composes both
    // features, so neither feature depends on the other.
    return BlocConsumer<WalletBloc, WalletState>(
      listener: (context, wallet) {
        final balance = context.read<BalanceBloc>();
        if (wallet is WalletConnected) {
          balance.add(BalanceRequested(wallet.session.address));
        } else {
          balance.add(const BalanceCleared());
          // Wallet gone: forget the login on this device. Only for a real
          // disconnect, not for a transient error or a wrong-network state.
          if (wallet is WalletDisconnected) {
            context.read<AuthBloc>().add(const AuthSignOutRequested());
          }
        }
      },
      builder: (context, wallet) {
        final address = wallet is WalletConnected
            ? wallet.session.address
            : null;
        return RefreshIndicator(
          onRefresh: () async {
            if (address == null) return;
            final bloc = context.read<BalanceBloc>()
              ..add(BalanceRequested(address));
            // Keep the spinner until the new result arrives.
            await bloc.stream.firstWhere((s) => s is! BalanceLoading);
          },
          child: ListView(
            // Always scrollable so pull-to-refresh works on short content.
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              const WalletCard(),
              if (address != null) BalanceCard(address: address),
              if (wallet is WalletConnected)
                AuthCard(
                  address: wallet.session.address,
                  chainId: wallet.session.chainId,
                ),
              if (address != null)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.forum_outlined),
                    title: const Text('Message board'),
                    subtitle: const Text('Read and post on-chain messages'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(AppRoutes.board),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
