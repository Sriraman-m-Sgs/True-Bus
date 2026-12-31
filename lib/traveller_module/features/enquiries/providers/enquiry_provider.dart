import 'package:flutter/foundation.dart';
import 'package:true_travels/features/auth/services/auth_api_service.dart';
import 'package:true_travels/features/auth/services/auth_storage_service.dart';
import 'package:true_travels/features/bookings/models/booking_models.dart';
import 'package:true_travels/features/bookings/services/booking_api_service.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';

/// Data model representing a Traveller booking / enquiry trip item.
class BookingTripItem {
  final String id;
  final String? bookingCode;
  final String? bookingStatusCode;
  final String? busNumber;
  final String title;
  final String status; // 'Pending', 'Confirmed', 'Completed', 'Rejected', 'Cancelled'
  final String category; // 'Upcoming', 'Completed', 'Cancelled'
  final String route;
  final String date;
  final String seatCapacity;
  final double? rating;
  final String imageAsset;
  final String? vehicleId;
  final CustomerVehicleModel? vehicle;
  final String? tripPurpose;
  final String? seatsBooked;
  final String? approxKm;
  final String? ownerName;
  final String? ownerMobile;
  final String? vehicleFare;
  final String? taxesAndCharges;
  final String? totalPaid;
  final String? advanceAmount;
  final String? balanceAmount;
  final String? paymentStatus;
  final String? paymentMode;
  final String? transactionId;
  final BookingCancellation? cancellation;
  final bool isRemote;

  const BookingTripItem({
    required this.id,
    this.bookingCode,
    this.bookingStatusCode,
    this.busNumber,
    required this.title,
    required this.status,
    required this.category,
    required this.route,
    required this.date,
    required this.seatCapacity,
    this.rating,
    required this.imageAsset,
    this.vehicleId,
    this.vehicle,
    this.tripPurpose,
    this.seatsBooked,
    this.approxKm,
    this.ownerName,
    this.ownerMobile,
    this.vehicleFare,
    this.taxesAndCharges,
    this.totalPaid,
    this.advanceAmount,
    this.balanceAmount,
    this.paymentStatus,
    this.paymentMode,
    this.transactionId,
    this.cancellation,
    this.isRemote = false,
  });

  /// Canonical filter category ('Upcoming', 'Completed', or 'Cancelled').
  String get resolvedCategory {
    final code = (bookingStatusCode ?? '').trim();
    final lower = status.trim().toLowerCase();
    if (code == '6' || lower == 'completed') {
      return 'Completed';
    }
    if (code == '4' ||
        code == '5' ||
        lower == 'rejected' ||
        lower == 'declined' ||
        lower == 'cancelled' ||
        lower == 'canceled') {
      return 'Cancelled';
    }
    final catLower = category.trim().toLowerCase();
    if (catLower == 'completed') return 'Completed';
    if (catLower == 'cancelled' || catLower == 'canceled') return 'Cancelled';
    return 'Upcoming';
  }
}

/// Manages Traveller booking/enquiry trips and category filter state.
class EnquiryProvider extends ChangeNotifier {
  String _selectedTab = 'All';

  final List<BookingTripItem> _trips = [];

  List<BookingTripItem> _remoteBookings = const <BookingTripItem>[];
  bool _hasLoadedRemoteBookings = false;
  bool _isLoadingBookings = false;
  String? _bookingsError;
  bool _bookingsUnauthorized = false;
  Future<bool>? _fetchInFlight;
  int _bookingsRequestEpoch = 0;
  int _standaloneMyEnquiryMountCount = 0;

  String get selectedTab => _selectedTab;
  bool get hasLoadedRemoteBookings => _hasLoadedRemoteBookings;
  bool get isLoadingBookings => _isLoadingBookings;
  String? get bookingsError => _bookingsError;
  bool get bookingsUnauthorized => _bookingsUnauthorized;
  bool get hasStandaloneMyBookingsMounted => _standaloneMyEnquiryMountCount > 0;

  void setStandaloneMyBookingsMounted(bool mounted) {
    if (mounted) {
      _standaloneMyEnquiryMountCount++;
    } else if (_standaloneMyEnquiryMountCount > 0) {
      _standaloneMyEnquiryMountCount--;
    }
  }

  List<BookingTripItem> get trips => List.unmodifiable(
        _hasLoadedRemoteBookings ? _remoteBookings : _trips,
      );
  int get countAll => trips.length;
  int get countUpcoming =>
      trips.where((t) => t.resolvedCategory == 'Upcoming').length;
  int get countCompleted =>
      trips.where((t) => t.resolvedCategory == 'Completed').length;
  int get countCancelled =>
      trips.where((t) => t.resolvedCategory == 'Cancelled').length;

  List<BookingTripItem> get filteredTrips {
    if (_selectedTab == 'All') return trips;
    return trips.where((t) => t.resolvedCategory == _selectedTab).toList();
  }

  void setSelectedTab(String tab) {
    if (_selectedTab == tab) return;
    _selectedTab = tab;
    notifyListeners();
  }

  void addBookingTrip(BookingTripItem item) {
    if (_hasLoadedRemoteBookings) {
      _remoteBookings = [item, ..._remoteBookings];
    } else {
      _trips.insert(0, item);
    }
    notifyListeners();
  }

  /// Fetches the authenticated Customer's bookings using API `2521`.
  /// Clears demo trips immediately so hardcoded data is never shown as live records.
  Future<bool> fetchMyBookings({
    bool forceRefresh = false,
    String? cid,
    String? token,
  }) async {
    if (!forceRefresh && _hasLoadedRemoteBookings && _bookingsError == null) {
      return true;
    }
    if (_fetchInFlight != null) {
      return _fetchInFlight!;
    }

    final int requestEpoch = ++_bookingsRequestEpoch;
    final future = _performFetchMyBookings(
      requestEpoch: requestEpoch,
      cid: cid,
      token: token,
    );
    _fetchInFlight = future;
    try {
      return await future;
    } finally {
      if (identical(_fetchInFlight, future)) {
        _fetchInFlight = null;
      }
    }
  }

  Future<bool> _performFetchMyBookings({
    required int requestEpoch,
    String? cid,
    String? token,
  }) async {
    final resolvedToken =
        token?.trim() ?? (await AuthStorageService.getToken())?.trim() ?? '';
    if (_bookingsRequestEpoch != requestEpoch) {
      return false;
    }
    _hasLoadedRemoteBookings = true;
    _remoteBookings = const <BookingTripItem>[];
    _bookingsError = null;
    _bookingsUnauthorized = false;

    if (resolvedToken.isEmpty) {
      _bookingsUnauthorized = true;
      _bookingsError = 'Please login to view your bookings.';
      notifyListeners();
      return false;
    }

    _isLoadingBookings = true;
    notifyListeners();

    try {
      final response = await BookingApiService.fetchCustomerBookings(
        cid: cid,
        token: resolvedToken,
      );
      if (_bookingsRequestEpoch != requestEpoch) {
        return false;
      }
      if (response.error) {
        _remoteBookings = const <BookingTripItem>[];
        _bookingsError = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Unable to load your bookings.';
        return false;
      }

      _remoteBookings = response.data
          .map((item) => item.toBookingTripItem())
          .toList(growable: false);
      _bookingsError = null;
      return true;
    } on UnauthorizedApiException catch (e) {
      if (_bookingsRequestEpoch != requestEpoch) {
        return false;
      }
      _bookingsUnauthorized = true;
      _bookingsError = e.message;
      _remoteBookings = const <BookingTripItem>[];
      return false;
    } on BookingApiException catch (e) {
      if (_bookingsRequestEpoch != requestEpoch) {
        return false;
      }
      _bookingsError = e.message;
      _remoteBookings = const <BookingTripItem>[];
      return false;
    } catch (_) {
      if (_bookingsRequestEpoch != requestEpoch) {
        return false;
      }
      _bookingsError = 'Unable to load your bookings right now. Please try again.';
      _remoteBookings = const <BookingTripItem>[];
      return false;
    } finally {
      if (_bookingsRequestEpoch == requestEpoch) {
        _isLoadingBookings = false;
        notifyListeners();
      }
    }
  }

  /// Clears remote booking caches, filters, and loading/error state on logout
  /// or session expiry so another account never sees previous bookings.
  void clearSessionState() {
    _bookingsRequestEpoch++;
    _fetchInFlight = null;
    _selectedTab = 'All';
    _remoteBookings = const <BookingTripItem>[];
    _hasLoadedRemoteBookings = false;
    _isLoadingBookings = false;
    _bookingsError = null;
    _bookingsUnauthorized = false;
    notifyListeners();
  }
}

