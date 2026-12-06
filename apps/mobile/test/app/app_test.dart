import 'package:etched/app/app.dart';
import 'package:etched/core/config/app_config.dart';
import 'package:etched/core/di/service_locator.dart';
import 'package:etched/features/wallet/data/datasources/wallet_data_source.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_wallet_data_source.dart';

void main() {
  setUp(() async {
    await sl.reset();
    setupLocator(
      AppConfig.dev(),
      contextProvider: () => throw StateError('not used in this test'),
    );
    // Swap the real Reown data source for a fake before anything resolves it.
    sl.unregister<WalletDataSource>();
    sl.registerSingleton<WalletDataSource>(FakeWalletDataSource());
  });

  testWidgets('shows app name and a Connect button when no session', (
    tester,
  ) async {
    await tester.pumpWidget(EtchedApp(config: AppConfig.dev()));
    await tester.pumpAndSettle();

    expect(find.text('Etched Dev'), findsOneWidget);
    expect(find.text('Connect wallet'), findsOneWidget);
  });
}
