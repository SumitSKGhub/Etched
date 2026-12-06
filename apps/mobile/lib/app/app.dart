import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/config/app_config.dart';
import '../core/di/service_locator.dart';
import '../features/wallet/presentation/bloc/wallet_bloc.dart';
import '../features/wallet/presentation/bloc/wallet_event.dart';
import 'router.dart';
import 'theme.dart';

class EtchedApp extends StatefulWidget {
  const EtchedApp({required this.config, super.key});

  final AppConfig config;

  @override
  State<EtchedApp> createState() => _EtchedAppState();
}

class _EtchedAppState extends State<EtchedApp> {
  // Created once: rebuilding the app must not reset navigation or wallet.
  late final GoRouter _router = createRouter();
  late final WalletBloc _walletBloc = sl<WalletBloc>();

  @override
  void initState() {
    super.initState();
    // Wait for the first frame: the wallet picker needs the Navigator to
    // exist, and restoring a session may initialise the SDK.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _walletBloc.add(const WalletStarted());
    });
  }

  @override
  void dispose() {
    _walletBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<WalletBloc>.value(
      value: _walletBloc,
      child: MaterialApp.router(
        title: widget.config.appName,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        routerConfig: _router,
      ),
    );
  }
}
