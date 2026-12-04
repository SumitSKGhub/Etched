import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/config/app_config.dart';
import 'router.dart';
import 'theme.dart';

class EtchedApp extends StatefulWidget {
  const EtchedApp({required this.config, super.key});

  final AppConfig config;

  @override
  State<EtchedApp> createState() => _EtchedAppState();
}

class _EtchedAppState extends State<EtchedApp> {
  // Created once: rebuilding the app must not reset navigation.
  late final GoRouter _router = createRouter();

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: widget.config.appName,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      routerConfig: _router,
    );
  }
}
