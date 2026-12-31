import 'package:flutter/widgets.dart';

/// Root navigator key used for global session-expiry redirection to Login.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

/// Shared [RouteObserver] enabling mounted screens to refresh live backend data
/// when returning from pushed routes.
final RouteObserver<ModalRoute<void>> appRouteObserver =
    RouteObserver<ModalRoute<void>>();

