import 'package:firebase_analytics/firebase_analytics.dart';

import 'analytics_service.dart';

class FirebaseAnalyticsService implements AnalyticsService {
  const FirebaseAnalyticsService();

  @override
  Future<void> log(String event, {Map<String, Object>? parameters}) =>
      FirebaseAnalytics.instance.logEvent(name: event, parameters: parameters);
}
