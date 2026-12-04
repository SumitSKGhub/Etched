import 'package:etched/app/app.dart';
import 'package:etched/core/config/app_config.dart';
import 'package:etched/core/di/service_locator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() async {
    await sl.reset();
    setupLocator(AppConfig.dev());
  });

  testWidgets('shows app name and flavor from config', (tester) async {
    await tester.pumpWidget(EtchedApp(config: AppConfig.dev()));
    await tester.pumpAndSettle();

    expect(find.text('Etched Dev'), findsOneWidget);
    expect(find.text('Flavor: dev'), findsOneWidget);
  });
}
