import 'package:flutter/foundation.dart';

/// Manages Owner subscription plan selection shared between Subscription and Profile screens.
class OwnerSubscriptionProvider extends ChangeNotifier {
  String _currentPlan = 'Growing Fleet';

  String get currentPlan => _currentPlan;

  /// Switches to [planName] if different. Returns `true` when switched,
  /// or `false` if already active.
  bool switchPlan(String planName) {
    if (_currentPlan == planName) return false;
    _currentPlan = planName;
    notifyListeners();
    return true;
  }
}

