import 'package:flutter/foundation.dart';

/// Holds Owner subscription status shared across Owner Home, Workspace, Profile,
/// and Subscription screens without fabricated pricing or expiry dates until
/// backend subscription APIs are available.
class OwnerSubscriptionProvider extends ChangeNotifier {
  static const String unavailablePlanLabel = 'Subscription Unavailable';
  static const String unavailableStatusLabel = 'NOT CONFIGURED';
  static const String unavailableSummary =
      'Subscription plans are pending backend configuration.';

  bool get isSubscriptionConfigured => false;

  String? _currentPlan;

  String? get activePlanName => _currentPlan;

  String get currentPlan => _currentPlan ?? unavailablePlanLabel;

  String get statusLabel =>
      isSubscriptionConfigured ? 'ACTIVE' : unavailableStatusLabel;

  String get validitySummary =>
      isSubscriptionConfigured ? '' : unavailableSummary;

  bool switchPlan(String planName) {
    return false;
  }
}

