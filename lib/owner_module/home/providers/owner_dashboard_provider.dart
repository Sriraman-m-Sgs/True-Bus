import 'package:flutter/foundation.dart';
import 'package:true_travels/features/auth/services/auth_api_service.dart';
import 'package:true_travels/features/bookings/models/booking_models.dart';
import 'package:true_travels/features/bookings/services/booking_api_service.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';

/// Result returned after submitting API `2523` (Owner Accept / Reject).
class OwnerBookingDecisionOutcome {
  final bool success;
  final bool unauthorized;
  final String message;
  final BookingDecisionResponseModel? response;

  const OwnerBookingDecisionOutcome({
    required this.success,
    this.unauthorized = false,
    required this.message,
    this.response,
  });
}

/// Manages Owner dashboard navigation index and API `2522`/`2523` booking requests state.
class OwnerDashboardProvider extends ChangeNotifier {
  static const List<({String code, String label})> bookingStatusFilters = [
    (code: '0', label: 'All'),
    (code: '1', label: 'Pending'),
    (code: '2', label: 'Accepted'),
    (code: '3', label: 'Confirmed'),
    (code: '4', label: 'Rejected'),
    (code: '5', label: 'Cancelled'),
    (code: '6', label: 'Completed'),
  ];

  /// Resolves Owner Booking Status filter tabs dynamically from API `2508`
  /// list ID `909`, preserving `All` (`'0'`) as a UI-only filter option.
  static List<({String code, String label})> get resolvedBookingStatusFilters {
    final entries = OwnerListingDropdownConfig.bookingStatusEntries;
    if (entries.isEmpty) {
      return bookingStatusFilters;
    }
    final filters = <({String code, String label})>[
      (code: '0', label: 'All'),
    ];
    final seenCodes = <String>{'0'};
    for (final entry in entries) {
      final code = (entry.id ?? '').trim();
      final label = entry.label.trim();
      if (code.isEmpty || label.isEmpty || !seenCodes.add(code)) continue;
      filters.add((code: code, label: label));
    }
    return filters.length > 1
        ? List<({String code, String label})>.unmodifiable(filters)
        : bookingStatusFilters;
  }

  int _currentNavIndex = 0;

  // Legacy shared Owner home status fields preserved for compatibility;
  // live counts start at 0 until API 2522 populates them.
  String _bookingRequestStatus = 'pending'; // 'pending' | 'approved' | 'declined'
  String? _declineReason;
  int _pendingRequestsCount = 0;
  int _confirmedTripsCount = 0;

  // API 2522 / 2523 Owner Booking Requests state
  List<OwnerBookingItem> _ownerBookings = const <OwnerBookingItem>[];
  List<OwnerBookingItem> _dashboardAllBookingsCache = const <OwnerBookingItem>[];
  OwnerBookingCounts _ownerBookingCounts = const OwnerBookingCounts();
  String _selectedBookingStatusFilter = '0';
  bool _isOwnerBookingsLoading = false;
  bool _isOwnerBookingsRefreshing = false;
  bool _hasLoadedOwnerBookings = false;
  String? _ownerBookingsError;
  bool _isSubmittingBookingDecision = false;
  String? _bookingDecisionError;
  int _sessionEpoch = 0;

  int get currentNavIndex => _currentNavIndex;
  String get bookingRequestStatus => _bookingRequestStatus;
  String? get declineReason => _declineReason;
  int get pendingRequestsCount => _pendingRequestsCount;
  int get confirmedTripsCount => _confirmedTripsCount;

  List<OwnerBookingItem> get ownerBookings {
    final filter = _selectedBookingStatusFilter.trim();
    if (filter.isEmpty || filter == '0') {
      return List<OwnerBookingItem>.unmodifiable(_ownerBookings);
    }
    final filtered = _ownerBookings
        .where((b) => b.resolvedStatusCode == filter)
        .toList(growable: false);
    return List<OwnerBookingItem>.unmodifiable(filtered);
  }

  List<OwnerBookingItem> get allFetchedOwnerBookings =>
      List<OwnerBookingItem>.unmodifiable(_ownerBookings);

  List<OwnerBookingItem> get dashboardPendingBookings {
    final source = _dashboardAllBookingsCache.isNotEmpty
        ? _dashboardAllBookingsCache
        : _ownerBookings;
    return List<OwnerBookingItem>.unmodifiable(
      source.where((b) => b.isPending),
    );
  }

  List<OwnerBookingItem> get dashboardConfirmedBookings {
    final source = _dashboardAllBookingsCache.isNotEmpty
        ? _dashboardAllBookingsCache
        : _ownerBookings;
    return List<OwnerBookingItem>.unmodifiable(
      source.where((b) => b.resolvedStatusCode == '3'),
    );
  }

  OwnerBookingCounts get ownerBookingCounts => _ownerBookingCounts;
  String get selectedBookingStatusFilter => _selectedBookingStatusFilter;
  bool get isOwnerBookingsLoading => _isOwnerBookingsLoading;
  bool get isOwnerBookingsRefreshing => _isOwnerBookingsRefreshing;
  bool get hasLoadedOwnerBookings => _hasLoadedOwnerBookings;
  String? get ownerBookingsError => _ownerBookingsError;
  bool get isSubmittingBookingDecision => _isSubmittingBookingDecision;
  String? get bookingDecisionError => _bookingDecisionError;

  int countForStatusFilter(String statusCode) {
    final normalized = statusCode.trim();
    if (const {'0', '1', '2', '3', '4', '5', '6', ''}.contains(normalized)) {
      return _ownerBookingCounts.countForStatus(normalized);
    }
    final source = _dashboardAllBookingsCache.isNotEmpty
        ? _dashboardAllBookingsCache
        : _ownerBookings;
    return source.where((b) => b.resolvedStatusCode == normalized).length;
  }

  void setNavIndex(int index) {
    final clamped = index.clamp(0, 3);
    if (_currentNavIndex == clamped) return;
    _currentNavIndex = clamped;
    notifyListeners();
  }

  void switchToHome() {
    setNavIndex(0);
  }

  void openBookingsWithFilter(String statusCode) {
    final resolved = statusCode.trim().isEmpty ? '0' : statusCode.trim();
    _selectedBookingStatusFilter = resolved;
    _currentNavIndex = 1;
    notifyListeners();
  }

  /// Fetches Owner Booking Requests via API `2522`.
  Future<void> loadOwnerBookings({
    String? statusFilter,
    bool forceRefresh = false,
  }) async {
    final targetFilter = (statusFilter ?? _selectedBookingStatusFilter).trim();
    final resolvedFilter = targetFilter.isEmpty ? '0' : targetFilter;
    final bool filterChanged = resolvedFilter != _selectedBookingStatusFilter;
    _selectedBookingStatusFilter = resolvedFilter;

    if (!forceRefresh && _isOwnerBookingsLoading) return;

    final int epoch = _sessionEpoch;
    final bool showRefreshing =
        _hasLoadedOwnerBookings && !filterChanged && _ownerBookings.isNotEmpty;

    if (showRefreshing) {
      _isOwnerBookingsRefreshing = true;
    } else {
      _isOwnerBookingsLoading = true;
    }
    _ownerBookingsError = null;
    notifyListeners();

    try {
      final response = await BookingApiService.fetchOwnerBookings(
        status: resolvedFilter,
      );
      if (epoch != _sessionEpoch) return;

      _isOwnerBookingsLoading = false;
      _isOwnerBookingsRefreshing = false;

      if (response.error) {
        _ownerBookingsError = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Unable to load booking requests.';
        notifyListeners();
        return;
      }

      _ownerBookings = response.data;
      _hasLoadedOwnerBookings = true;
      _ownerBookingsError = null;

      if (resolvedFilter == '0') {
        _dashboardAllBookingsCache = response.data;
      } else if (resolvedFilter == '1') {
        final nonPending = _dashboardAllBookingsCache
            .where((b) => !b.isPending)
            .toList(growable: false);
        _dashboardAllBookingsCache =
            List<OwnerBookingItem>.unmodifiable([...response.data, ...nonPending]);
      }

      if (response.hasExplicitCounts || resolvedFilter == '0') {
        _ownerBookingCounts = response.counts;
      } else {
        _ownerBookingCounts = _ownerBookingCounts.copyWithStatusCount(
          resolvedFilter,
          response.data.length,
        );
      }

      _pendingRequestsCount = _ownerBookingCounts.pending;
      _confirmedTripsCount = _ownerBookingCounts.confirmed;
      notifyListeners();
    } on UnauthorizedApiException catch (e) {
      if (epoch != _sessionEpoch) return;
      _isOwnerBookingsLoading = false;
      _isOwnerBookingsRefreshing = false;
      _ownerBookingsError = e.message;
      notifyListeners();
    } on BookingApiException catch (e) {
      if (epoch != _sessionEpoch) return;
      _isOwnerBookingsLoading = false;
      _isOwnerBookingsRefreshing = false;
      _ownerBookingsError = e.message;
      notifyListeners();
    } catch (_) {
      if (epoch != _sessionEpoch) return;
      _isOwnerBookingsLoading = false;
      _isOwnerBookingsRefreshing = false;
      _ownerBookingsError =
          'Unable to load booking requests right now. Please try again.';
      notifyListeners();
    }
  }

  /// Submits Owner Accept / Decline (`type: 2523`) using [bookingId] and
  /// [decision] (`'accept'` or `'reject'`), never updating status optimistically.
  ///
  /// Optional [reason] is validated and passed to [BookingApiService] for
  /// future backend decline-reason parameter readiness.
  Future<OwnerBookingDecisionOutcome> submitOwnerBookingDecision({
    required String bookingId,
    required String decision,
    String? reason,
  }) async {
    if (_isSubmittingBookingDecision) {
      return const OwnerBookingDecisionOutcome(
        success: false,
        message: 'A booking action is already in progress. Please wait.',
      );
    }
    if (decision.trim().toLowerCase() == 'reject' &&
        reason != null &&
        reason.trim().isEmpty) {
      return const OwnerBookingDecisionOutcome(
        success: false,
        message: 'Please select or enter a decline reason.',
      );
    }

    final int epoch = _sessionEpoch;
    _isSubmittingBookingDecision = true;
    _bookingDecisionError = null;
    notifyListeners();

    try {
      final response = await BookingApiService.submitOwnerBookingDecision(
        bookingId: bookingId,
        decision: decision,
        reason: reason,
      );
      if (epoch != _sessionEpoch) {
        return const OwnerBookingDecisionOutcome(
          success: false,
          message: 'Session changed. Please login again.',
        );
      }

      if (response.error) {
        final msg = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Unable to update booking request.';
        _isSubmittingBookingDecision = false;
        _bookingDecisionError = msg;
        notifyListeners();
        return OwnerBookingDecisionOutcome(
          success: false,
          message: msg,
          response: response,
        );
      }

      _isSubmittingBookingDecision = false;
      _bookingDecisionError = null;
      notifyListeners();

      // Refresh API 2522 after backend success so list & counts stay in sync.
      await loadOwnerBookings(
        statusFilter: _selectedBookingStatusFilter,
        forceRefresh: true,
      );

      final successMsg = response.errorMsg.isNotEmpty
          ? response.errorMsg
          : (decision == 'accept'
              ? 'Booking accepted successfully.'
              : 'Booking declined successfully.');
      return OwnerBookingDecisionOutcome(
        success: true,
        message: successMsg,
        response: response,
      );
    } on UnauthorizedApiException catch (e) {
      if (epoch != _sessionEpoch) {
        return OwnerBookingDecisionOutcome(
          success: false,
          unauthorized: true,
          message: e.message,
        );
      }
      _isSubmittingBookingDecision = false;
      _bookingDecisionError = e.message;
      notifyListeners();
      return OwnerBookingDecisionOutcome(
        success: false,
        unauthorized: true,
        message: e.message,
      );
    } on BookingApiException catch (e) {
      if (epoch != _sessionEpoch) {
        return OwnerBookingDecisionOutcome(
          success: false,
          message: e.message,
        );
      }
      _isSubmittingBookingDecision = false;
      _bookingDecisionError = e.message;
      notifyListeners();
      return OwnerBookingDecisionOutcome(
        success: false,
        message: e.message,
      );
    } catch (_) {
      const msg =
          'Unable to process your booking decision right now. Please try again.';
      if (epoch == _sessionEpoch) {
        _isSubmittingBookingDecision = false;
        _bookingDecisionError = msg;
        notifyListeners();
      }
      return const OwnerBookingDecisionOutcome(
        success: false,
        message: msg,
      );
    }
  }

  /// Clears session-scoped Owner booking requests cache and resets nav index on logout/expiry.
  void resetSessionState() {
    _sessionEpoch++;
    _currentNavIndex = 0;
    _ownerBookings = const <OwnerBookingItem>[];
    _dashboardAllBookingsCache = const <OwnerBookingItem>[];
    _ownerBookingCounts = const OwnerBookingCounts();
    _selectedBookingStatusFilter = '0';
    _isOwnerBookingsLoading = false;
    _isOwnerBookingsRefreshing = false;
    _hasLoadedOwnerBookings = false;
    _ownerBookingsError = null;
    _isSubmittingBookingDecision = false;
    _bookingDecisionError = null;
    _bookingRequestStatus = 'pending';
    _declineReason = null;
    _pendingRequestsCount = 0;
    _confirmedTripsCount = 0;
    notifyListeners();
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
