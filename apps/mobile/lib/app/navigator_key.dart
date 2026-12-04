import 'package:flutter/widgets.dart';

/// The root Navigator's key. Lets code outside the widget tree (the wallet
/// data source) find a context that can show the wallet picker.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);
