import 'package:flutter/material.dart';

import '../core/config/app_config.dart';
import '../core/di/service_locator.dart';

/// Placeholder landing screen. Real screens arrive feature by feature.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final config = sl<AppConfig>();
    return Scaffold(
      appBar: AppBar(title: Text(config.appName)),
      body: Center(child: Text('Flavor: ${config.flavor.name}')),
    );
  }
}
