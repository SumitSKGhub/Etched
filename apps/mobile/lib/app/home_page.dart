import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/config/app_config.dart';
import '../core/di/service_locator.dart';
import '../core/monitoring/crash_reporter.dart';
import '../core/monitoring/feature_flags.dart';
import 'router.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/auth/presentation/bloc/auth_event.dart';
import '../features/auth/presentation/widgets/auth_card.dart';
import '../features/token/presentation/bloc/balance_bloc.dart';
import '../features/token/presentation/bloc/balance_event.dart';
import '../features/token/presentation/bloc/balance_state.dart';
import '../features/token/presentation/bloc/token_balance_bloc.dart';
import '../features/token/presentation/bloc/token_balance_event.dart';
import '../features/token/presentation/bloc/token_balance_state.dart';
import '../features/token/presentation/pages/send_page.dart';
import '../features/token/presentation/widgets/token_balance_card.dart';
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
        BlocProvider<TokenBalanceBloc>(create: _createTokenBalanceBloc),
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

  TokenBalanceBloc _createTokenBalanceBloc(BuildContext context) {
    final bloc = sl<TokenBalanceBloc>();
    final wallet = context.read<WalletBloc>().state;
    if (wallet is WalletConnected) {
      bloc.add(TokenBalanceRequested(wallet.session.address));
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
        final token = context.read<TokenBalanceBloc>();
        if (wallet is WalletConnected) {
          balance.add(BalanceRequested(wallet.session.address));
          token.add(TokenBalanceRequested(wallet.session.address));
        } else {
          balance.add(const BalanceCleared());
          token.add(const TokenBalanceCleared());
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
            final eth = context.read<BalanceBloc>();
            final token = context.read<TokenBalanceBloc>();
            // Pick up changed remote flags (send on/off) on every refresh.
            await sl<FeatureFlags>().refresh();
            eth.add(BalanceRequested(address));
            token.add(TokenBalanceRequested(address));
            // Keep the spinner until both new results arrive.
            await Future.wait([
              eth.stream.firstWhere((s) => s is! BalanceLoading),
              token.stream.firstWhere((s) => s is! TokenBalanceLoading),
            ]);
          },
          child: ListView(
            // Always scrollable so pull-to-refresh works on short content.
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              const WalletCard(),
              if (address != null) BalanceCard(address: address),
              if (address != null && AppConfig.isTokenConfigured)
                // Rebuilds when the balance reloads (pull-to-refresh), which is
                // also when the flag was just refreshed.
                BlocBuilder<TokenBalanceBloc, TokenBalanceState>(
                  builder: (context, _) => TokenBalanceCard(
                    address: address,
                    sendEnabled: sl<FeatureFlags>().tokenSendEnabled,
                    onSend: (loaded) => _openSend(context, address, loaded),
                  ),
                ),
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
              if (address != null)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.history),
                    title: const Text('History'),
                    subtitle: const Text('Transactions sent from this app'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () =>
                        context.push(AppRoutes.history, extra: address),
                  ),
                ),
              // Dev flavor only: proves Crashlytics receives crashes.
              if (sl<AppConfig>().isDev)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.bug_report_outlined),
                    title: const Text('Test crash (dev only)'),
                    subtitle: const Text('Closes the app and reports a crash'),
                    onTap: sl<CrashReporter>().testCrash,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Opens the Send screen. When a transfer went through (the screen pops with
/// `true`), reload both balances.
Future<void> _openSend(
  BuildContext context,
  String address,
  TokenBalanceLoaded loaded,
) async {
  // Checked again at tap time: the button may have been built before the
  // latest flag values arrived.
  if (!sl<FeatureFlags>().tokenSendEnabled) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sending is turned off right now.')),
    );
    return;
  }
  final sent = await context.push<bool>(
    AppRoutes.send,
    extra: SendArgs(address: address, balance: loaded.balance),
  );
  if (sent == true && context.mounted) {
    context.read<BalanceBloc>().add(BalanceRequested(address));
    context.read<TokenBalanceBloc>().add(TokenBalanceRequested(address));
  }
}
