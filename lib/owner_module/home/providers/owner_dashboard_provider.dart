import 'package:flutter/foundation.dart';

/// Manages Owner dashboard navigation index and shared booking request status.
class OwnerDashboardProvider extends ChangeNotifier {
  int _currentNavIndex = 0;

  // Shared booking request status across OwnerHomeScreen, OwnerBookingsScreen, and OwnerBookingDetailsScreen
  String _bookingRequestStatus = 'pending'; // 'pending' | 'approved' | 'declined'
  String? _declineReason;
  int _pendingRequestsCount = 2;
  int _confirmedTripsCount = 3;

  int get currentNavIndex => _currentNavIndex;
  String get bookingRequestStatus => _bookingRequestStatus;
  String? get declineReason => _declineReason;
  int get pendingRequestsCount => _pendingRequestsCount;
  int get confirmedTripsCount => _confirmedTripsCount;

  void setNavIndex(int index) {
    final clamped = index.clamp(0, 3);
    if (_currentNavIndex == clamped) return;
    _currentNavIndex = clamped;
    notifyListeners();
  }

  void switchToHome() {
    setNavIndex(0);
  }

  void approveBookingRequest() {
    _bookingRequestStatus = 'approved';
    _declineReason = null;
    if (_pendingRequestsCount > 0) {
      _pendingRequestsCount--;
    }
    _confirmedTripsCount++;
    notifyListeners();
  }

  void declineBookingRequest({String? reason}) {
    _bookingRequestStatus = 'declined';
    _declineReason = reason;
    if (_pendingRequestsCount > 0) {
      _pendingRequestsCount--;
    }
    notifyListeners();
  }
}

