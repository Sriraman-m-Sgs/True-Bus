import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:true_travels/features/auth/services/auth_api_service.dart';
import 'package:true_travels/features/auth/services/auth_session_coordinator.dart';
import 'package:true_travels/features/auth/services/auth_storage_service.dart';
import 'package:true_travels/features/bookings/models/booking_models.dart';
import 'package:true_travels/features/common/api/api_config.dart';
import 'package:true_travels/features/common/api/api_logger.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/owner_module/listing/services/bus_api_service.dart';

class BookingApiException implements Exception {
  final String message;

  const BookingApiException(this.message);

  @override
  String toString() => message;
}

/// Service integrating TRUE BUS booking backend APIs (`type: 2519`,
/// `type: 2520`, `type: 2521`, `type: 2522`, `type: 2523`, `type: 2524`,
/// `type: 2525`) using the shared `ApiWrapper` and session infrastructure.
class BookingApiService {
  BookingApiService._();

  static const String bookingInsertType = '2519';
  static const String bookingDetailType = '2520';
  static const String customerBookingsType = '2521';
  static const String ownerBookingsType = '2522';
  static const String ownerBookingDecisionType = '2523';
  static const String customerCancelBookingType = '2524';
  static const String customerAdvancePaymentType = '2525';

  static const String defaultLt = BusApiService.defaultLt;
  static const String defaultLn = BusApiService.defaultLn;

  static Future<bool>? _dropdownLoadInFlight;
  static String? _lastDropdownError;

  static String? get lastDropdownError => _lastDropdownError;

  static bool get _hasCompleteBookingDropdownConfig =>
      OwnerListingDropdownConfig.hasBookingDropdownOptions &&
      OwnerListingDropdownConfig.hasPaymentMethodOptions &&
      OwnerListingDropdownConfig.hasBookingStatusOptions;

  /// Ensures API `2508` dropdown lists (including `905`–`910`) are loaded when
  /// missing from [OwnerListingDropdownConfig], without skipping Payment Method
  /// (`910`) or Booking Status (`909`) if other categories loaded earlier.
  static Future<bool> ensureBookingDropdownOptionsLoaded({
    String? cid,
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _hasCompleteBookingDropdownConfig) {
      _lastDropdownError = null;
      return true;
    }
    if (!forceRefresh && _dropdownLoadInFlight != null) {
      return _dropdownLoadInFlight!;
    }

    final future = _performEnsureBookingDropdownOptionsLoaded(cid: cid);
    _dropdownLoadInFlight = future;
    try {
      return await future;
    } finally {
      if (identical(_dropdownLoadInFlight, future)) {
        _dropdownLoadInFlight = null;
      }
    }
  }

  static Future<bool> _performEnsureBookingDropdownOptionsLoaded({
    String? cid,
  }) async {
    _lastDropdownError = null;
    try {
      final response = await BusApiService.fetchDropdownMasterList(cid: cid);
      if (!response.error && response.hasAnyOptions) {
        OwnerListingDropdownConfig.configure(
          vehicleCategories: response.vehicleCategories
              .map((e) => e.toConfigOption())
              .toList(growable: false),
          acTypes: response.acTypes
              .map((e) => e.toConfigOption())
              .toList(growable: false),
          seatingLayouts: response.seatingLayouts
              .map((e) => e.toConfigOption())
              .toList(growable: false),
          fuelTypes: response.fuelTypes
              .map((e) => e.toConfigOption())
              .toList(growable: false),
          amenities: response.amenities
              .map((e) => e.toConfigOption())
              .toList(growable: false),
          listingStatuses: response.busStatuses
              .map((e) => e.toConfigOption())
              .toList(growable: false),
          tripTypes: response.tripTypes
              .map((e) => e.toConfigOption())
              .toList(growable: false),
          tripPurposes: response.tripPurposes
              .map((e) => e.toConfigOption())
              .toList(growable: false),
          bookingFors: response.bookingFors
              .map((e) => e.toConfigOption())
              .toList(growable: false),
          altRelations: response.altRelations
              .map((e) => e.toConfigOption())
              .toList(growable: false),
          bookingStatuses: response.bookingStatuses
              .map((e) => e.toConfigOption())
              .toList(growable: false),
          paymentMethods: response.paymentMethods
              .map((e) => e.toConfigOption())
              .toList(growable: false),
          sortOptions: response.sortOptions
              .map((e) => e.toConfigOption())
              .toList(growable: false),
          markAsRemoteLoaded: true,
        );
        if (!OwnerListingDropdownConfig.hasBookingDropdownOptions) {
          _lastDropdownError =
              'Booking options are unavailable right now. Please try again.';
        }
        return OwnerListingDropdownConfig.hasBookingDropdownOptions;
      }
      _lastDropdownError = response.errorMsg.isNotEmpty
          ? response.errorMsg
          : 'Unable to load booking dropdown options.';
    } on BusApiException catch (e) {
      _lastDropdownError = e.message;
    } catch (_) {
      _lastDropdownError =
          'Unable to load booking options right now. Please retry.';
    }
    return OwnerListingDropdownConfig.hasBookingDropdownOptions;
  }

  /// Creates a new Customer booking (`type: 2519`).
  ///
  /// Requires a valid Customer `f_token` and an actual backend `bus_id`.
  static Future<BookingCreateResponseModel> createBooking(
    BookingCreateRequest request, {
    String? cid,
    String? token,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final resolvedBusId = request.busId.trim();
    if (!_isValidBackendId(resolvedBusId)) {
      throw const BookingApiException(
        'A valid backend vehicle ID is required before creating a booking.',
      );
    }

    final credentials = await _requireAuthenticatedCredentials(
      cid: cid,
      token: token,
    );
    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final fields = request.toMultipartFields(
      cid: credentials.cid,
      token: credentials.token,
      deviceId: resolvedDeviceId,
      lt: lt,
      ln: ln,
    );

    final decoded = await _postFormData(
      fields,
      apiName: 'Booking Insert API (type: $bookingInsertType)',
      httpErrorMessagePrefix: 'Unable to submit booking',
      fallbackErrorMessage:
          'Unable to submit your booking right now. Please try again.',
      isCustomerOnlyEndpoint: true,
    );

    return BookingCreateResponseModel.fromJson(decoded);
  }

  /// Fetches full details for a single booking (`type: 2520`).
  ///
  /// Accessible with either an authenticated Customer or Owner `f_token`.
  static Future<BookingDetailResponseModel> fetchBookingDetails({
    required String bookingId,
    String? cid,
    String? token,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final resolvedBookingId = bookingId.trim();
    if (!_isValidBackendId(resolvedBookingId)) {
      throw const BookingApiException(
        'Invalid booking ID. Please try again.',
      );
    }

    final credentials = await _requireAuthenticatedCredentials(
      cid: cid,
      token: token,
    );
    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final Map<String, String> body = {
      'cid': credentials.cid,
      'type': bookingDetailType,
      'token': credentials.token,
      'id': resolvedBookingId,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    final decoded = await _postFormData(
      body,
      apiName: 'Booking Detail View API (type: $bookingDetailType)',
      httpErrorMessagePrefix: 'Unable to load booking details',
      fallbackErrorMessage:
          'Unable to load booking details right now. Please try again.',
    );

    return BookingDetailResponseModel.fromJson(decoded);
  }

  /// Fetches the authenticated Customer's bookings (`type: 2521`).
  static Future<BookingListResponseModel> fetchCustomerBookings({
    String? cid,
    String? token,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final credentials = await _requireAuthenticatedCredentials(
      cid: cid,
      token: token,
    );
    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final Map<String, String> body = {
      'cid': credentials.cid,
      'type': customerBookingsType,
      'token': credentials.token,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    final decoded = await _postFormData(
      body,
      apiName: 'Customer My Bookings API (type: $customerBookingsType)',
      httpErrorMessagePrefix: 'Unable to load your bookings',
      fallbackErrorMessage:
          'Unable to load your bookings right now. Please try again.',
      isCustomerOnlyEndpoint: true,
    );

    return BookingListResponseModel.fromJson(decoded);
  }

  /// Fetches the authenticated Owner's booking requests (`type: 2522`).
  ///
  /// Pass [status] = `'0'` for All, or `'1'`..`'6'` to filter by status.
  static Future<OwnerBookingListResponseModel> fetchOwnerBookings({
    String status = '0',
    String? cid,
    String? token,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final credentials = await _requireAuthenticatedCredentials(
      cid: cid,
      token: token,
    );
    final resolvedDeviceId = await DeviceInfoService.getDeviceId();
    final resolvedStatus = status.trim().isEmpty ? '0' : status.trim();

    final Map<String, String> body = {
      'cid': credentials.cid,
      'type': ownerBookingsType,
      'token': credentials.token,
      'status': resolvedStatus,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    final decoded = await _postFormData(
      body,
      apiName: 'Owner Booking Requests API (type: $ownerBookingsType)',
      httpErrorMessagePrefix: 'Unable to load booking requests',
      fallbackErrorMessage:
          'Unable to load booking requests right now. Please try again.',
      isOwnerOnlyEndpoint: true,
    );

    return OwnerBookingListResponseModel.fromJson(
      decoded,
      requestedStatus: resolvedStatus,
    );
  }

  /// Accepts or declines a Pending booking request (`type: 2523`).
  ///
  /// [decision] must be `'accept'` or `'reject'`.
  /// Optional [reason] is packaged in [OwnerDeclineBookingRequest] for
  /// API-readiness, while HTTP multipart fields strictly remain aligned with
  /// verified API `2523` (`cid`, `type`, `token`, `id`, `decision`,
  /// `device_id`, `lt`, `ln`) until backend documents a decline-reason key.
  static Future<BookingDecisionResponseModel> submitOwnerBookingDecision({
    required String bookingId,
    required String decision,
    String? reason,
    String? cid,
    String? token,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final resolvedBookingId = bookingId.trim();
    if (!_isValidBackendId(resolvedBookingId)) {
      throw const BookingApiException(
        'Invalid booking ID. Please try again.',
      );
    }

    final normalizedDecision = decision.trim().toLowerCase();
    if (normalizedDecision != 'accept' && normalizedDecision != 'reject') {
      throw const BookingApiException(
        'Invalid booking decision requested.',
      );
    }

    final preparedDeclineRequest = normalizedDecision == 'reject'
        ? OwnerDeclineBookingRequest(
            bookingId: resolvedBookingId,
            reason: reason,
          )
        : null;

    final credentials = await _requireAuthenticatedCredentials(
      cid: cid,
      token: token,
    );
    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final Map<String, String> body = {
      'cid': credentials.cid,
      'type': ownerBookingDecisionType,
      'token': credentials.token,
      'id': preparedDeclineRequest?.bookingId ?? resolvedBookingId,
      'decision': normalizedDecision,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    final decoded = await _postFormData(
      body,
      apiName: 'Owner Booking Decision API (type: $ownerBookingDecisionType)',
      httpErrorMessagePrefix: 'Unable to update booking status',
      fallbackErrorMessage:
          'Unable to process your booking decision right now. Please try again.',
      isOwnerOnlyEndpoint: true,
    );

    return BookingDecisionResponseModel.fromJson(decoded);
  }

  /// Cancels a Customer booking (`type: 2524`).
  ///
  /// Uses the authenticated Customer `f_token` (never an Owner token) and
  /// sends the actual backend `id`. Optional [reason] is packaged in
  /// [CustomerCancelBookingRequest] ahead of backend reason-field support.
  static Future<CustomerCancelBookingResponseModel> cancelCustomerBooking({
    required String bookingId,
    String? reason,
    String? cid,
    String? token,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final resolvedBookingId = bookingId.trim();
    if (!_isValidBackendId(resolvedBookingId)) {
      throw const BookingApiException(
        'Invalid booking ID. Please try again.',
      );
    }

    final preparedRequest = CustomerCancelBookingRequest(
      bookingId: resolvedBookingId,
      reason: reason,
    );

    final credentials = await _requireCustomerCredentials(
      cid: cid,
      token: token,
    );
    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final Map<String, String> body = {
      'cid': credentials.cid,
      'type': customerCancelBookingType,
      'token': credentials.token,
      'id': preparedRequest.bookingId,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    final decoded = await _postFormData(
      body,
      apiName: 'Customer Cancel Booking API (type: $customerCancelBookingType)',
      httpErrorMessagePrefix: 'Unable to cancel booking',
      fallbackErrorMessage:
          'Unable to cancel your booking right now. Please try again.',
      isCustomerOnlyEndpoint: true,
    );

    return CustomerCancelBookingResponseModel.fromJson(decoded);
  }

  /// Marks 20% advance payment in test mode (`type: 2525`) for an Accepted booking.
  ///
  /// Resolves [paymentMethod] (`UPI`, `Card`, `Net Banking` or IDs `1`, `2`, `3`)
  /// using API `2508` list ID `910` and always sends the numeric value.
  static Future<CustomerAdvancePaymentResponseModel> markAdvancePaid({
    required String bookingId,
    required String paymentMethod,
    String? cid,
    String? token,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final resolvedBookingId = bookingId.trim();
    if (!_isValidBackendId(resolvedBookingId)) {
      throw const BookingApiException(
        'Invalid booking ID. Please try again.',
      );
    }

    final resolvedMethodId =
        OwnerListingDropdownConfig.resolvePaymentMethodId(paymentMethod);
    if (resolvedMethodId == null ||
        resolvedMethodId.isEmpty ||
        !RegExp(r'^\d+$').hasMatch(resolvedMethodId)) {
      throw const BookingApiException(
        'Please select a valid payment method.',
      );
    }

    final credentials = await _requireCustomerCredentials(
      cid: cid,
      token: token,
    );
    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final Map<String, String> body = {
      'cid': credentials.cid,
      'type': customerAdvancePaymentType,
      'token': credentials.token,
      'id': resolvedBookingId,
      'payment_method': resolvedMethodId,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    final decoded = await _postFormData(
      body,
      apiName:
          'Customer Advance Payment API (type: $customerAdvancePaymentType)',
      httpErrorMessagePrefix: 'Unable to process advance payment',
      fallbackErrorMessage:
          'Unable to process your advance payment right now. Please try again.',
      isCustomerOnlyEndpoint: true,
    );

    return CustomerAdvancePaymentResponseModel.fromJson(decoded);
  }

  static Future<({String cid, String token})> _requireCustomerCredentials({
    String? cid,
    String? token,
  }) async {
    if (token == null && await _isOwnerSessionActive()) {
      throw const BookingApiException(
        'This action is available for Customer accounts only.',
      );
    }
    return _requireAuthenticatedCredentials(
      cid: cid,
      token: token,
    );
  }

  static bool _isValidBackendId(String rawId) {
    final trimmed = rawId.trim();
    if (trimmed.isEmpty) return false;
    final lower = trimmed.toLowerCase();
    if (lower == '0' || lower == 'null' || lower == 'undefined') return false;
    if (lower.startsWith('veh_') ||
        lower.startsWith('bk-') ||
        lower.startsWith('phase') ||
        lower.startsWith('sample_')) {
      return false;
    }
    final numeric = int.tryParse(trimmed);
    if (numeric != null && numeric <= 0) return false;
    return true;
  }

  static Future<({String cid, String token})> _requireAuthenticatedCredentials({
    String? cid,
    String? token,
  }) async {
    final resolvedCid = cid != null
        ? cid.trim()
        : ((await AuthStorageService.getCid()) ?? ApiConfig.cid);
    final resolvedToken = token != null
        ? token.trim()
        : ((await AuthStorageService.getToken()) ?? '');

    if (resolvedCid.isEmpty || resolvedToken.isEmpty) {
      throw const UnauthorizedApiException(
        'Authentication session is missing or expired. Please login again.',
      );
    }
    return (cid: resolvedCid, token: resolvedToken);
  }

  static bool _isExplicitTokenExpiryMessage(String message) {
    final normalized = message.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    return normalized.contains('session logged out') ||
        normalized.contains('please login again') ||
        normalized.contains('please log in again') ||
        normalized.contains('session expired') ||
        normalized.contains('expired') ||
        normalized.contains('invalid token') ||
        normalized.contains('token invalid');
  }

  static bool _isRoleMismatchErrorMessage(String message) {
    final normalized = message.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    return normalized.contains('customer') ||
        normalized.contains('owner') ||
        normalized.contains('role') ||
        normalized.contains('permission') ||
        normalized.contains('not allowed') ||
        normalized.contains('access denied') ||
        normalized.contains('forbidden');
  }

  static Future<bool> _isOwnerSessionActive() async {
    try {
      final session = await AuthStorageService.readVerifiedSession();
      final cusType = (session['cus_type'] ?? '').trim();
      final cusTypeName = (session['cus_type_name'] ?? '').trim().toLowerCase();
      return cusType == '1' || cusTypeName == 'owner';
    } catch (_) {
      return false;
    }
  }

  static Future<bool> _isCustomerSessionActive() async {
    try {
      final session = await AuthStorageService.readVerifiedSession();
      final cusType = (session['cus_type'] ?? '').trim();
      final cusTypeName = (session['cus_type_name'] ?? '').trim().toLowerCase();
      return cusType == '2' ||
          cusTypeName == 'customer' ||
          cusTypeName == 'traveller';
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, dynamic>> _postFormData(
    Map<String, String> body, {
    Duration timeout = const Duration(seconds: 30),
    required String apiName,
    required String httpErrorMessagePrefix,
    required String fallbackErrorMessage,
    bool isCustomerOnlyEndpoint = false,
    bool isOwnerOnlyEndpoint = false,
  }) async {
    try {
      final response = await ApiWrapper.postFormData(
        ApiConfig.baseUri,
        apiName: apiName,
        body: body,
        timeout: timeout,
      );

      if (response.statusCode == 401 || response.statusCode == 403) {
        if (response.statusCode == 403 &&
            isCustomerOnlyEndpoint &&
            await _isOwnerSessionActive()) {
          throw const BookingApiException(
            'This action is available for Customer accounts only.',
          );
        }
        if (response.statusCode == 403 &&
            isOwnerOnlyEndpoint &&
            await _isCustomerSessionActive()) {
          throw const BookingApiException(
            'This action is available for Owner accounts only.',
          );
        }
        final msg =
            'Session expired or unauthorized (HTTP ${response.statusCode}).';
        await AuthSessionCoordinator.notifySessionExpired(msg);
        throw UnauthorizedApiException(msg);
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BookingApiException(
          '$httpErrorMessagePrefix (HTTP ${response.statusCode}).',
        );
      }

      final dynamic decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        const error = BookingApiException(
          'Unexpected response format from server. Please try again.',
        );
        ApiLogger.logError(
          apiName: apiName,
          method: 'POST',
          url: ApiConfig.baseUri,
          error: error,
        );
        throw error;
      }

      final bool hasBodyToken = (body['token'] ?? '').trim().isNotEmpty;
      if (hasBodyToken &&
          (decoded['error'] == true || decoded['error'] == 'true')) {
        final rawErrorMsg = decoded['error_msg']?.toString().trim() ?? '';
        final bool explicitExpiry =
            _isExplicitTokenExpiryMessage(rawErrorMsg);
        final bool roleMismatchMsg =
            (isCustomerOnlyEndpoint || isOwnerOnlyEndpoint) &&
                _isRoleMismatchErrorMessage(rawErrorMsg);
        final bool genericUnauthorized = !explicitExpiry &&
            !roleMismatchMsg &&
            AuthSessionCoordinator.isUnauthorizedErrorMessage(rawErrorMsg);

        if (explicitExpiry) {
          final msg = rawErrorMsg.isNotEmpty
              ? rawErrorMsg
              : 'Session logged out. Please login again.';
          await AuthSessionCoordinator.notifySessionExpired(msg);
          throw UnauthorizedApiException(msg);
        }

        if (roleMismatchMsg) {
          return decoded;
        }

        if (genericUnauthorized) {
          if (isCustomerOnlyEndpoint && await _isOwnerSessionActive()) {
            return decoded;
          }
          if (isOwnerOnlyEndpoint && await _isCustomerSessionActive()) {
            return decoded;
          }
          final msg = rawErrorMsg.isNotEmpty
              ? rawErrorMsg
              : 'Session logged out. Please login again.';
          await AuthSessionCoordinator.notifySessionExpired(msg);
          throw UnauthorizedApiException(msg);
        }
      }

      return decoded;
    } on UnauthorizedApiException {
      rethrow;
    } on BookingApiException {
      rethrow;
    } on TimeoutException {
      throw const BookingApiException(
        'Request timed out. Please check your internet connection and try again.',
      );
    } on SocketException {
      throw const BookingApiException(
        'No internet connection. Please check your network and try again.',
      );
    } on http.ClientException {
      throw const BookingApiException(
        'Network error while connecting to server. Please try again.',
      );
    } on FormatException catch (e) {
      ApiLogger.logError(
        apiName: apiName,
        method: 'POST',
        url: ApiConfig.baseUri,
        error: e,
      );
      throw const BookingApiException(
        'Invalid response received from server. Please try again.',
      );
    } catch (_) {
      throw BookingApiException(fallbackErrorMessage);
    }
  }
}

