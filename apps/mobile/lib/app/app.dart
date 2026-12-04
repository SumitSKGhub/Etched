import 'package:flutter/material.dart';

import '../core/config/app_config.dart';

/// Placeholder root widget. Replaced by the go_router + theme version later.
class EtchedApp extends StatelessWidget {
  const EtchedApp({required this.config, super.key});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: config.appName,
      home: Scaffold(
        body: Center(child: Text('${config.appName} (${config.flavor.name})')),
      ),
    );
  }
}
