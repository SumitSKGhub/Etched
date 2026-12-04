import 'package:flutter/material.dart';

import '../core/config/app_config.dart';
import '../core/di/service_locator.dart';
import '../features/wallet/presentation/widgets/wallet_card.dart';

/// Landing screen. Feature cards get added here as features are built.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final config = sl<AppConfig>();
    return Scaffold(
      appBar: AppBar(title: Text(config.appName)),
      body: const Padding(
        padding: EdgeInsets.all(16),
        child: Column(children: [WalletCard()]),
      ),
    );
  }
}
