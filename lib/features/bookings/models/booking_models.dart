import 'package:true_travels/features/common/api/api_config.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';

String _parseSafeString(dynamic value) {
  if (value == null) return '';
  final trimmed = value.toString().trim();
  if (trimmed.toLowerCase() == 'null' || trimmed.toLowerCase() == 'undefined') {
    return '';
  }
  return trimmed;
}

bool _parseBool(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value == 1;
  final normalized = value?.toString().trim().toLowerCase() ?? '';
  return normalized == 'true' || normalized == '1';
}

int? _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  final trimmed = _parseSafeString(value);
  if (trimmed.isEmpty) return null;
  return int.tryParse(trimmed) ?? double.tryParse(trimmed)?.toInt();
}

String _normalizeAmountText(dynamic raw) {
  final text = _parseSafeString(raw);
  if (text.isEmpty) return '';
  final stripped = text.replaceAll(',', '');
  final numVal = num.tryParse(stripped);
  if (numVal == null) return text;
  if (numVal == numVal.roundToDouble()) {
    return numVal.toInt().toString();
  }
  return numVal.toStringAsFixed(2);
}

String formatCurrencyAmount(dynamic raw) {
  final text = _normalizeAmountText(raw);
  if (text.isEmpty) return '';
  if (text.contains('₹')) return text;
  return '₹$text';
}

String normalizeBookingStatusLabel({
  required String statusCode,
  required String statusName,
}) {
  final named = statusName.trim();
  if (named.isNotEmpty) return named;
  final fromConfig = OwnerListingDropdownConfig.resolveLabelForId(
    OwnerListingDropdownConfig.bookingStatusEntries,
    statusCode,
  );
  if (fromConfig != null && fromConfig.trim().isNotEmpty) {
    return fromConfig.trim();
  }
  switch (statusCode.trim()) {
    case '1':
      return 'Pending';
    case '2':
      return 'Accepted';
    case '3':
      return 'Confirmed';
    case '4':
      return 'Rejected';
    case '5':
      return 'Cancelled';
    case '6':
      return 'Completed';
    default:
      return statusCode.trim();
  }
}

String formatBookingDisplayPaymentStatus(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  final words = trimmed
      .replaceAll('_', ' ')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList(growable: false);
  if (words.isEmpty) return '';
  return words
      .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
      .join(' ');
}

class BookingCancellationReasons {
  BookingCancellationReasons._();

  static const String otherOption = 'Other';

  static const List<String> customerReasons = <String>[
    'Change in travel plans',
    'Booking created by mistake',
    'Found another vehicle',
    'Travel no longer required',
    otherOption,
  ];

  static const List<String> ownerDeclineReasons = <String>[
    'Vehicle unavailable',
    'Driver unavailable',
    'Schedule conflict',
    'Unable to serve the requested route',
    otherOption,
  ];

  /// Validates and trims the selected reason (requiring non-empty custom text
  /// when [otherOption] is chosen). Returns `null` when invalid.
  static String? resolveReason({
    required String? selectedReason,
    String? customReason,
  }) {
    final selected = (selectedReason ?? '').trim();
    if (selected.isEmpty) return null;
    if (selected == otherOption) {
      final custom = (customReason ?? '').trim();
      return custom.isEmpty ? null : custom;
    }
    return selected;
  }
}

/// Optional booking cancellation or rejection metadata provided by backend APIs.
///
/// Missing fields stay `null` so UI screens never fabricate actors, reasons,
/// or timestamps before backend cancellation support is deployed.
class BookingCancellation {
  final String? cancelledBy;
  final String? cancellationReason;
  final String? cancelledAt;

  const BookingCancellation({
    this.cancelledBy,
    this.cancellationReason,
    this.cancelledAt,
  });

  bool get hasAnyField =>
      (cancelledBy != null && cancelledBy!.trim().isNotEmpty) ||
      (cancellationReason != null && cancellationReason!.trim().isNotEmpty) ||
      (cancelledAt != null && cancelledAt!.trim().isNotEmpty);

  static String? normalizeCancelledBy(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    switch (trimmed.toLowerCase()) {
      case '1':
      case 'owner':
      case 'bus_owner':
      case 'operator':
        return 'Owner';
      case '2':
      case 'customer':
      case 'traveller':
      case 'traveler':
      case 'user':
        return 'Customer';
      default:
        return trimmed;
    }
  }

  static BookingCancellation? maybeFromMap(Map<String, dynamic> json) {
    if (json.isEmpty) return null;
    final dynamic rawNested =
        json['cancellation'] ?? json['cancellation_info'];
    final Map<String, dynamic> nestedMap = rawNested is Map
        ? rawNested.map((k, v) => MapEntry(k.toString(), v))
        : const <String, dynamic>{};

    final rawActor = _parseSafeString(
      nestedMap['cancelled_by'] ??
          nestedMap['canceled_by'] ??
          nestedMap['cancelled_by_role'] ??
          nestedMap['canceled_by_role'] ??
          nestedMap['cancelled_by_type'] ??
          nestedMap['canceled_by_type'] ??
          nestedMap['rejected_by'] ??
          json['cancelled_by'] ??
          json['canceled_by'] ??
          json['cancelled_by_role'] ??
          json['canceled_by_role'] ??
          json['cancelled_by_type'] ??
          json['canceled_by_type'] ??
          json['rejected_by'],
    );
    final rawStatus = _parseSafeString(
      json['booking_status'] ?? json['status'],
    );
    final bool isTerminalCancelled = rawStatus == '4' || rawStatus == '5';

    final rawReason = _parseSafeString(
      nestedMap['cancellation_reason'] ??
          nestedMap['cancel_reason'] ??
          nestedMap['decline_reason'] ??
          nestedMap['reject_reason'] ??
          nestedMap['rejection_reason'] ??
          nestedMap['reason'] ??
          json['cancellation_reason'] ??
          json['cancel_reason'] ??
          json['decline_reason'] ??
          json['reject_reason'] ??
          json['rejection_reason'] ??
          (isTerminalCancelled ? json['reason'] : null),
    );

    final rawAt = _parseSafeString(
      nestedMap['cancelled_at'] ??
          nestedMap['canceled_at'] ??
          nestedMap['cancellation_date'] ??
          nestedMap['cancel_date'] ??
          nestedMap['rejected_at'] ??
          nestedMap['declined_at'] ??
          json['cancelled_at'] ??
          json['canceled_at'] ??
          json['cancellation_date'] ??
          json['cancel_date'] ??
          json['rejected_at'] ??
          json['declined_at'],
    );

    final model = BookingCancellation(
      cancelledBy: normalizeCancelledBy(rawActor),
      cancellationReason: rawReason.isNotEmpty ? rawReason : null,
      cancelledAt: rawAt.isNotEmpty ? rawAt : null,
    );
    return model.hasAnyField ? model : null;
  }

  Map<String, dynamic> toJson() => {
        if (cancelledBy != null && cancelledBy!.trim().isNotEmpty)
          'cancelled_by': cancelledBy,
        if (cancellationReason != null &&
            cancellationReason!.trim().isNotEmpty)
          'cancellation_reason': cancellationReason,
        if (cancelledAt != null && cancelledAt!.trim().isNotEmpty)
          'cancelled_at': cancelledAt,
      };
}

/// Request model preparing Customer Booking Cancellation (`type: 2524`)
/// with a validated cancellation reason ahead of backend reason-field support.
class CustomerCancelBookingRequest {
  final String bookingId;
  final String? reason;

  const CustomerCancelBookingRequest({
    required this.bookingId,
    this.reason,
  });

  String? get normalizedReason {
    final trimmed = (reason ?? '').trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

/// Request model preparing Owner Booking Decline (`type: 2523`, `decision: reject`)
/// with a validated decline reason ahead of backend reason-field support.
class OwnerDeclineBookingRequest {
  final String bookingId;
  final String? reason;

  const OwnerDeclineBookingRequest({
    required this.bookingId,
    this.reason,
  });

  String? get normalizedReason {
    final trimmed = (reason ?? '').trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

/// Request payload encapsulating all required and optional fields for API `2519`.
class BookingCreateRequest {
  final String busId;
  final String tripTypeId;
  final String pickup;
  final String destination;
  final String departDate;
  final String returnDate;
  final int passengers;
  final String approxKm;
  final String customerName;
  final String customerMobile;

  // Optional API 2519 fields
  final String? pickupTime;
  final String? purposeId;
  final String? notes;
  final String? customerEmail;
  final String? bookingForId;
  final String? whatsappUpdates;
  final String? address;
  final String? city;
  final String? pincode;
  final String? altName;
  final String? altMobile;
  final String? relationId;
  final String? company;
  final String? gstin;

  const BookingCreateRequest({
    required this.busId,
    required this.tripTypeId,
    required this.pickup,
    required this.destination,
    required this.departDate,
    required this.returnDate,
    required this.passengers,
    required this.approxKm,
    required this.customerName,
    required this.customerMobile,
    this.pickupTime,
    this.purposeId,
    this.notes,
    this.customerEmail,
    this.bookingForId,
    this.whatsappUpdates,
    this.address,
    this.city,
    this.pincode,
    this.altName,
    this.altMobile,
    this.relationId,
    this.company,
    this.gstin,
  });

  Map<String, String> toMultipartFields({
    required String cid,
    required String token,
    required String deviceId,
    required String lt,
    required String ln,
  }) {
    final fields = <String, String>{
      'cid': cid.trim(),
      'type': '2519',
      'token': token.trim(),
      'bus_id': busId.trim(),
      'trip_type': tripTypeId.trim(),
      'pickup': pickup.trim(),
      'destination': destination.trim(),
      'depart_date': departDate.trim(),
      'return_date': returnDate.trim(),
      'passengers': passengers.toString(),
      'approx_km': approxKm.trim(),
      'customer_name': customerName.trim(),
      'customer_mobile': customerMobile.trim(),
      'device_id': deviceId.trim(),
      'lt': lt.trim(),
      'ln': ln.trim(),
    };

    void putOptional(String key, String? value) {
      final trimmed = value?.trim() ?? '';
      if (trimmed.isNotEmpty) {
        fields[key] = trimmed;
      }
    }

    putOptional('pickup_time', pickupTime);
    putOptional('purpose', purposeId);
    putOptional('notes', notes);
    putOptional('customer_email', customerEmail);
    putOptional('booking_for', bookingForId);
    putOptional('whatsapp_updates', whatsappUpdates);
    putOptional('address', address);
    putOptional('city', city);
    putOptional('pincode', pincode);
    putOptional('alt_name', altName);
    putOptional('alt_mobile', altMobile);
    putOptional('relation', relationId);
    putOptional('company', company);
    putOptional('gstin', gstin);

    return fields;
  }
}

/// Typed response model for Booking Insert / Create API (`type: 2519`).
class BookingCreateResponseModel {
  final bool error;
  final String errorMsg;
  final String? bookingId;
  final String bookingCode;
  final String busId;
  final String status;
  final String statusName;
  final String paymentStatus;
  final String totalAmount;
  final String advanceAmount;
  final String balanceAmount;
  final Map<String, dynamic> rawJson;

  const BookingCreateResponseModel({
    required this.error,
    required this.errorMsg,
    required this.bookingId,
    required this.bookingCode,
    required this.busId,
    required this.status,
    required this.statusName,
    required this.paymentStatus,
    required this.totalAmount,
    required this.advanceAmount,
    required this.balanceAmount,
    required this.rawJson,
  });

  bool get isSuccess => !error;

  String get resolvedStatusLabel => normalizeBookingStatusLabel(
        statusCode: status,
        statusName: statusName,
      );

  factory BookingCreateResponseModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final Map<String, dynamic> dataMap = rawData is Map
        ? rawData.map((k, v) => MapEntry(k.toString(), v))
        : const <String, dynamic>{};

    final rawId = _parseSafeString(
      dataMap['id'] ??
          dataMap['booking_id'] ??
          json['booking_id'] ??
          json['id'],
    );
    final int? numericId = int.tryParse(rawId);
    final String? normalizedId =
        (rawId.isEmpty || (numericId != null && numericId <= 0)) ? null : rawId;

    return BookingCreateResponseModel(
      error: _parseBool(json['error']),
      errorMsg: _parseSafeString(
        json['error_msg'] ?? json['message'] ?? json['msg'],
      ),
      bookingId: normalizedId,
      bookingCode: _parseSafeString(
        dataMap['booking_code'] ??
            dataMap['code'] ??
            json['booking_code'] ??
            json['code'],
      ),
      busId: _parseSafeString(dataMap['bus_id'] ?? json['bus_id']),
      status: _parseSafeString(dataMap['status'] ?? json['status']),
      statusName: _parseSafeString(
        dataMap['status_name'] ?? json['status_name'],
      ),
      paymentStatus: _parseSafeString(
        dataMap['payment_status'] ?? json['payment_status'],
      ),
      totalAmount: _normalizeAmountText(
        dataMap['total_amount'] ?? json['total_amount'],
      ),
      advanceAmount: _normalizeAmountText(
        dataMap['advance_amount'] ?? json['advance_amount'],
      ),
      balanceAmount: _normalizeAmountText(
        dataMap['balance_amount'] ?? json['balance_amount'],
      ),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

/// Complete booking record returned by Booking Detail View API (`type: 2520`).
class BookingDetailModel {
  final String bookingId;
  final String bookingCode;
  final String busId;
  final String busName;
  final String busNumber;
  final String busImage;
  final String customerId;
  final String customerName;
  final String customerMobile;
  final String customerEmail;
  final String ownerId;
  final String ownerName;
  final String ownerMobile;
  final String tripType;
  final String tripTypeName;
  final String pickup;
  final String destination;
  final String departDate;
  final String returnDate;
  final String pickupTime;
  final int? passengers;
  final String approxKm;
  final String purpose;
  final String purposeName;
  final String notes;
  final String bookingFor;
  final String bookingForName;
  final String address;
  final String city;
  final String pincode;
  final String altName;
  final String altMobile;
  final String relation;
  final String relationName;
  final String company;
  final String gstin;
  final String totalAmount;
  final String advanceAmount;
  final String balanceAmount;
  final String paymentStatus;
  final String bookingStatus;
  final String bookingStatusName;
  final BookingCancellation? cancellation;
  final Map<String, dynamic> rawJson;

  const BookingDetailModel({
    required this.bookingId,
    required this.bookingCode,
    required this.busId,
    required this.busName,
    required this.busNumber,
    required this.busImage,
    required this.customerId,
    required this.customerName,
    required this.customerMobile,
    required this.customerEmail,
    required this.ownerId,
    required this.ownerName,
    required this.ownerMobile,
    required this.tripType,
    required this.tripTypeName,
    required this.pickup,
    required this.destination,
    required this.departDate,
    required this.returnDate,
    required this.pickupTime,
    this.passengers,
    required this.approxKm,
    required this.purpose,
    required this.purposeName,
    required this.notes,
    required this.bookingFor,
    required this.bookingForName,
    required this.address,
    required this.city,
    required this.pincode,
    required this.altName,
    required this.altMobile,
    required this.relation,
    required this.relationName,
    required this.company,
    required this.gstin,
    required this.totalAmount,
    required this.advanceAmount,
    required this.balanceAmount,
    required this.paymentStatus,
    required this.bookingStatus,
    required this.bookingStatusName,
    this.cancellation,
    required this.rawJson,
  });

  String get displayBookingRef =>
      bookingCode.isNotEmpty ? bookingCode : bookingId;

  String get resolvedTripTypeLabel {
    if (tripTypeName.isNotEmpty) return tripTypeName;
    final fromConfig = OwnerListingDropdownConfig.resolveLabelForId(
      OwnerListingDropdownConfig.tripTypeEntries,
      tripType,
    );
    return fromConfig ?? tripType;
  }

  String get resolvedPurposeLabel {
    if (purposeName.isNotEmpty) return purposeName;
    final fromConfig = OwnerListingDropdownConfig.resolveLabelForId(
      OwnerListingDropdownConfig.tripPurposeEntries,
      purpose,
    );
    return fromConfig ?? purpose;
  }

  String get resolvedBookingStatus => normalizeBookingStatusLabel(
        statusCode: bookingStatus,
        statusName: bookingStatusName,
      );

  String get resolvedPaymentStatus =>
      formatBookingDisplayPaymentStatus(paymentStatus);

  String get formattedRoute {
    if (pickup.isNotEmpty && destination.isNotEmpty) {
      return '$pickup → $destination';
    }
    return pickup.isNotEmpty ? pickup : destination;
  }

  String get formattedTravelDates {
    if (departDate.isNotEmpty &&
        returnDate.isNotEmpty &&
        returnDate != departDate) {
      return '$departDate → $returnDate';
    }
    return departDate.isNotEmpty ? departDate : returnDate;
  }

  factory BookingDetailModel.fromJson(Map<String, dynamic> json) {
    final rawBus = json['bus'];
    final busMap = rawBus is Map
        ? rawBus.map((k, v) => MapEntry(k.toString(), v))
        : const <String, dynamic>{};
    final rawCustomer = json['customer'];
    final custMap = rawCustomer is Map
        ? rawCustomer.map((k, v) => MapEntry(k.toString(), v))
        : const <String, dynamic>{};
    final rawOwner = json['owner'];
    final ownerMap = rawOwner is Map
        ? rawOwner.map((k, v) => MapEntry(k.toString(), v))
        : const <String, dynamic>{};

    return BookingDetailModel(
      bookingId: _parseSafeString(json['id'] ?? json['booking_id']),
      bookingCode: _parseSafeString(json['booking_code'] ?? json['code']),
      busId: _parseSafeString(json['bus_id'] ?? busMap['id']),
      busName: _parseSafeString(
        json['bus_name'] ?? busMap['bus_name'] ?? busMap['name'],
      ),
      busNumber: _parseSafeString(
        json['bus_number'] ?? json['reg_number'] ?? busMap['bus_number'],
      ),
      busImage: ApiConfig.resolveMediaUrl(
        _parseSafeString(
          json['cover_photo'] ??
              json['bus_photo'] ??
              json['bus_image'] ??
              json['image'] ??
              busMap['cover_photo'] ??
              busMap['image'],
        ),
      ),
      customerId: _parseSafeString(json['customer_id'] ?? custMap['id']),
      customerName: _parseSafeString(
        json['customer_name'] ?? json['cus_name'] ?? custMap['name'],
      ),
      customerMobile: _parseSafeString(
        json['customer_mobile'] ??
            json['cus_mobile'] ??
            json['mobile'] ??
            custMap['mobile'],
      ),
      customerEmail: _parseSafeString(
        json['customer_email'] ?? json['email'] ?? custMap['email'],
      ),
      ownerId: _parseSafeString(json['owner_id'] ?? ownerMap['id']),
      ownerName: _parseSafeString(json['owner_name'] ?? ownerMap['name']),
      ownerMobile: _parseSafeString(
        json['owner_mobile'] ?? json['owner_phone'] ?? ownerMap['mobile'],
      ),
      tripType: _parseSafeString(json['trip_type']),
      tripTypeName: _parseSafeString(json['trip_type_name']),
      pickup: _parseSafeString(json['pickup'] ?? json['pickup_location']),
      destination: _parseSafeString(
        json['destination'] ?? json['drop_location'],
      ),
      departDate: _parseSafeString(
        json['depart_date'] ?? json['departure_date'],
      ),
      returnDate: _parseSafeString(json['return_date']),
      pickupTime: _parseSafeString(json['pickup_time']),
      passengers: _parseInt(json['passengers'] ?? json['passenger_count']),
      approxKm: _parseSafeString(json['approx_km']),
      purpose: _parseSafeString(json['purpose'] ?? json['trip_purpose']),
      purposeName: _parseSafeString(
        json['purpose_name'] ?? json['trip_purpose_name'],
      ),
      notes: _parseSafeString(json['notes']),
      bookingFor: _parseSafeString(json['booking_for']),
      bookingForName: _parseSafeString(json['booking_for_name']),
      address: _parseSafeString(json['address']),
      city: _parseSafeString(json['city']),
      pincode: _parseSafeString(json['pincode']),
      altName: _parseSafeString(json['alt_name']),
      altMobile: _parseSafeString(json['alt_mobile']),
      relation: _parseSafeString(json['relation']),
      relationName: _parseSafeString(json['relation_name']),
      company: _parseSafeString(json['company']),
      gstin: _parseSafeString(json['gstin']),
      totalAmount: _normalizeAmountText(json['total_amount']),
      advanceAmount: _normalizeAmountText(json['advance_amount']),
      balanceAmount: _normalizeAmountText(json['balance_amount']),
      paymentStatus: _parseSafeString(json['payment_status']),
      bookingStatus: _parseSafeString(
        json['booking_status'] ?? json['status'],
      ),
      bookingStatusName: _parseSafeString(
        json['booking_status_name'] ?? json['status_name'],
      ),
      cancellation: BookingCancellation.maybeFromMap(json),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

/// Response wrapper for Booking Detail View API (`type: 2520`).
class BookingDetailResponseModel {
  final bool error;
  final String errorMsg;
  final BookingDetailModel? detail;
  final Map<String, dynamic> rawJson;

  const BookingDetailResponseModel({
    required this.error,
    required this.errorMsg,
    required this.detail,
    required this.rawJson,
  });

  bool get isSuccess => !error && detail != null;

  factory BookingDetailResponseModel.fromJson(Map<String, dynamic> json) {
    final bool hasError = _parseBool(json['error']);
    final rawData = json['data'];
    Map<String, dynamic>? detailMap;
    if (rawData is Map) {
      detailMap = rawData.map((k, v) => MapEntry(k.toString(), v));
    } else if (!hasError &&
        (json.containsKey('booking_code') ||
            json.containsKey('pickup') ||
            json.containsKey('id'))) {
      detailMap = json;
    }

    return BookingDetailResponseModel(
      error: hasError,
      errorMsg: _parseSafeString(
        json['error_msg'] ?? json['message'] ?? json['msg'],
      ),
      detail: (!hasError && detailMap != null)
          ? BookingDetailModel.fromJson(detailMap)
          : null,
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

/// Single booking list summary returned by API `2521` (Customer My Bookings).
class CustomerBookingItem {
  final String id;
  final String bookingCode;
  final String busId;
  final String busName;
  final String busNumber;
  final String busPhotoUrl;
  final String pickup;
  final String destination;
  final String departDate;
  final String returnDate;
  final int? passengers;
  final String approxKm;
  final String ownerName;
  final String ownerMobile;
  final String status;
  final String statusName;
  final String paymentStatus;
  final String totalAmount;
  final String advanceAmount;
  final String balanceAmount;
  final String tripTypeName;
  final String purposeName;
  final BookingCancellation? cancellation;
  final Map<String, dynamic> rawJson;

  const CustomerBookingItem({
    required this.id,
    required this.bookingCode,
    required this.busId,
    required this.busName,
    required this.busNumber,
    required this.busPhotoUrl,
    required this.pickup,
    required this.destination,
    required this.departDate,
    required this.returnDate,
    this.passengers,
    this.approxKm = '',
    this.ownerName = '',
    this.ownerMobile = '',
    required this.status,
    required this.statusName,
    required this.paymentStatus,
    required this.totalAmount,
    required this.advanceAmount,
    required this.balanceAmount,
    required this.tripTypeName,
    required this.purposeName,
    this.cancellation,
    required this.rawJson,
  });

  String get resolvedStatusLabel => normalizeBookingStatusLabel(
        statusCode: status,
        statusName: statusName,
      );

  String get resolvedCategory {
    final code = status.trim();
    final lower = resolvedStatusLabel.trim().toLowerCase();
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
    return 'Upcoming';
  }

  String get formattedRoute {
    if (pickup.isNotEmpty && destination.isNotEmpty) {
      return '$pickup → $destination';
    }
    return pickup.isNotEmpty ? pickup : destination;
  }

  String get formattedDateRange {
    if (departDate.isNotEmpty &&
        returnDate.isNotEmpty &&
        returnDate != departDate) {
      return '$departDate → $returnDate';
    }
    return departDate.isNotEmpty ? departDate : returnDate;
  }

  BookingTripItem toBookingTripItem() {
    final title = busName.isNotEmpty
        ? busName
        : (busNumber.isNotEmpty ? busNumber : 'Vehicle Booking');
    final seatText = passengers != null && passengers! > 0
        ? '$passengers Passengers'
        : 'Booked';
    final formattedTotal = formatCurrencyAmount(totalAmount);
    final formattedAdvance = formatCurrencyAmount(advanceAmount);
    final formattedBalance = formatCurrencyAmount(balanceAmount);

    return BookingTripItem(
      id: id,
      bookingCode: bookingCode.isNotEmpty ? bookingCode : null,
      bookingStatusCode: status.isNotEmpty ? status : null,
      busNumber: busNumber.isNotEmpty ? busNumber : null,
      title: title,
      status: resolvedStatusLabel.isNotEmpty ? resolvedStatusLabel : 'Pending',
      category: resolvedCategory,
      route: formattedRoute,
      date: formattedDateRange,
      seatCapacity: seatText,
      seatsBooked: passengers != null ? '$passengers Passengers' : null,
      approxKm: approxKm.isNotEmpty ? approxKm : null,
      ownerName: ownerName.isNotEmpty ? ownerName : null,
      ownerMobile: ownerMobile.isNotEmpty ? ownerMobile : null,
      rating: null,
      imageAsset: busPhotoUrl,
      vehicleId: busId.isNotEmpty ? busId : null,
      tripPurpose: purposeName.isNotEmpty ? purposeName : null,
      totalPaid: formattedTotal.isNotEmpty ? formattedTotal : null,
      advanceAmount: formattedAdvance.isNotEmpty ? formattedAdvance : null,
      balanceAmount: formattedBalance.isNotEmpty ? formattedBalance : null,
      paymentStatus: paymentStatus.isNotEmpty
          ? formatBookingDisplayPaymentStatus(paymentStatus)
          : null,
      cancellation: cancellation,
      isRemote: true,
    );
  }

  factory CustomerBookingItem.fromJson(Map<String, dynamic> json) {
    final rawBus = json['bus'];
    final busMap = rawBus is Map
        ? rawBus.map((k, v) => MapEntry(k.toString(), v))
        : const <String, dynamic>{};
    final rawOwner = json['owner'];
    final ownerMap = rawOwner is Map
        ? rawOwner.map((k, v) => MapEntry(k.toString(), v))
        : const <String, dynamic>{};

    return CustomerBookingItem(
      id: _parseSafeString(json['id'] ?? json['booking_id']),
      bookingCode: _parseSafeString(json['booking_code'] ?? json['code']),
      busId: _parseSafeString(json['bus_id'] ?? busMap['id']),
      busName: _parseSafeString(
        json['bus_name'] ?? busMap['bus_name'] ?? busMap['name'],
      ),
      busNumber: _parseSafeString(
        json['bus_number'] ?? json['reg_number'] ?? busMap['bus_number'],
      ),
      busPhotoUrl: ApiConfig.resolveMediaUrl(
        _parseSafeString(
          json['cover_photo'] ??
              json['bus_photo'] ??
              json['bus_image'] ??
              json['image'] ??
              busMap['cover_photo'] ??
              busMap['image'],
        ),
      ),
      pickup: _parseSafeString(json['pickup'] ?? json['pickup_location']),
      destination: _parseSafeString(
        json['destination'] ?? json['drop_location'],
      ),
      departDate: _parseSafeString(
        json['depart_date'] ?? json['departure_date'],
      ),
      returnDate: _parseSafeString(json['return_date']),
      passengers: _parseInt(json['passengers'] ?? json['passenger_count']),
      approxKm: _parseSafeString(json['approx_km']),
      ownerName: _parseSafeString(json['owner_name'] ?? ownerMap['name']),
      ownerMobile: _parseSafeString(
        json['owner_mobile'] ?? json['owner_phone'] ?? ownerMap['mobile'],
      ),
      status: _parseSafeString(json['booking_status'] ?? json['status']),
      statusName: _parseSafeString(
        json['booking_status_name'] ?? json['status_name'],
      ),
      paymentStatus: _parseSafeString(json['payment_status']),
      totalAmount: _normalizeAmountText(json['total_amount']),
      advanceAmount: _normalizeAmountText(json['advance_amount']),
      balanceAmount: _normalizeAmountText(json['balance_amount']),
      tripTypeName: _parseSafeString(json['trip_type_name']),
      purposeName: _parseSafeString(
        json['purpose_name'] ?? json['trip_purpose_name'],
      ),
      cancellation: BookingCancellation.maybeFromMap(json),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

/// Response wrapper for Customer My Bookings List API (`type: 2521`).
class BookingListResponseModel {
  final bool error;
  final String errorMsg;
  final int count;
  final List<CustomerBookingItem> data;
  final Map<String, dynamic> rawJson;

  const BookingListResponseModel({
    required this.error,
    required this.errorMsg,
    required this.count,
    required this.data,
    required this.rawJson,
  });

  bool get isSuccess => !error;

  factory BookingListResponseModel.fromJson(Map<String, dynamic> json) {
    final List<CustomerBookingItem> items = <CustomerBookingItem>[];
    final rawData = json['data'];
    if (rawData is List) {
      for (final rawEntry in rawData) {
        if (rawEntry is Map) {
          final map = rawEntry.map((k, v) => MapEntry(k.toString(), v));
          final item = CustomerBookingItem.fromJson(map);
          if (item.id.isNotEmpty || item.bookingCode.isNotEmpty) {
            items.add(item);
          }
        }
      }
    }
    return BookingListResponseModel(
      error: _parseBool(json['error']),
      errorMsg: _parseSafeString(
        json['error_msg'] ?? json['message'] ?? json['msg'],
      ),
      count: _parseInt(json['count']) ?? items.length,
      data: List<CustomerBookingItem>.unmodifiable(items),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

/// Status counts summary for Owner Booking Requests (`type: 2522`).
class OwnerBookingCounts {
  final int all;
  final int pending;
  final int accepted;
  final int confirmed;
  final int rejected;
  final int cancelled;
  final int completed;

  const OwnerBookingCounts({
    this.all = 0,
    this.pending = 0,
    this.accepted = 0,
    this.confirmed = 0,
    this.rejected = 0,
    this.cancelled = 0,
    this.completed = 0,
  });

  int countForStatus(String statusCode) {
    switch (statusCode.trim()) {
      case '0':
      case '':
        return all;
      case '1':
        return pending;
      case '2':
        return accepted;
      case '3':
        return confirmed;
      case '4':
        return rejected;
      case '5':
        return cancelled;
      case '6':
        return completed;
      default:
        return 0;
    }
  }

  OwnerBookingCounts copyWithStatusCount(String statusCode, int value) {
    switch (statusCode.trim()) {
      case '0':
      case '':
        return copyWith(all: value);
      case '1':
        return copyWith(pending: value);
      case '2':
        return copyWith(accepted: value);
      case '3':
        return copyWith(confirmed: value);
      case '4':
        return copyWith(rejected: value);
      case '5':
        return copyWith(cancelled: value);
      case '6':
        return copyWith(completed: value);
      default:
        return this;
    }
  }

  OwnerBookingCounts copyWith({
    int? all,
    int? pending,
    int? accepted,
    int? confirmed,
    int? rejected,
    int? cancelled,
    int? completed,
  }) {
    return OwnerBookingCounts(
      all: all ?? this.all,
      pending: pending ?? this.pending,
      accepted: accepted ?? this.accepted,
      confirmed: confirmed ?? this.confirmed,
      rejected: rejected ?? this.rejected,
      cancelled: cancelled ?? this.cancelled,
      completed: completed ?? this.completed,
    );
  }

  factory OwnerBookingCounts.fromItems(List<OwnerBookingItem> items) {
    int p = 0;
    int a = 0;
    int c = 0;
    int r = 0;
    int x = 0;
    int d = 0;
    for (final item in items) {
      switch (item.resolvedStatusCode) {
        case '1':
          p++;
          break;
        case '2':
          a++;
          break;
        case '3':
          c++;
          break;
        case '4':
          r++;
          break;
        case '5':
          x++;
          break;
        case '6':
          d++;
          break;
      }
    }
    return OwnerBookingCounts(
      all: items.length,
      pending: p,
      accepted: a,
      confirmed: c,
      rejected: r,
      cancelled: x,
      completed: d,
    );
  }

  static ({OwnerBookingCounts counts, bool hasExplicitBreakdown}) parseFromJson(
    Map<String, dynamic> json,
    List<OwnerBookingItem> items, {
    String? requestedStatus,
  }) {
    final rawData = json['data'];
    final Map<String, dynamic>? nestedMap = rawData is Map
        ? rawData.map((k, v) => MapEntry(k.toString(), v))
        : null;

    final dynamic rawCounts = json['counts'] ??
        json['status_counts'] ??
        json['summary'] ??
        json['data_counts'] ??
        nestedMap?['counts'] ??
        nestedMap?['status_counts'] ??
        nestedMap?['summary'];

    final Map<String, dynamic> countMap = rawCounts is Map
        ? rawCounts.map((k, v) => MapEntry(k.toString().toLowerCase(), v))
        : const <String, dynamic>{};

    int? readAny(List<String> mapKeys, List<String> rootKeys) {
      for (final k in mapKeys) {
        final v = _parseInt(countMap[k]);
        if (v != null) return v;
      }
      for (final k in rootKeys) {
        final v = _parseInt(json[k]);
        if (v != null) return v;
      }
      return null;
    }

    final int? parsedAll = readAny(
      ['all', 'total', 'total_count', 'all_count', '0'],
      ['total_count', 'all_count'],
    );
    final int? parsedPending = readAny(
      ['pending', 'pending_count', '1'],
      ['pending_count'],
    );
    final int? parsedAccepted = readAny(
      ['accepted', 'accepted_count', '2'],
      ['accepted_count'],
    );
    final int? parsedConfirmed = readAny(
      ['confirmed', 'confirmed_count', '3'],
      ['confirmed_count'],
    );
    final int? parsedRejected = readAny(
      ['rejected', 'rejected_count', '4'],
      ['rejected_count'],
    );
    final int? parsedCancelled = readAny(
      ['cancelled', 'canceled', 'cancelled_count', 'canceled_count', '5'],
      ['cancelled_count', 'canceled_count'],
    );
    final int? parsedCompleted = readAny(
      ['completed', 'completed_count', '6'],
      ['completed_count'],
    );

    final bool hasExplicit = parsedPending != null ||
        parsedAccepted != null ||
        parsedConfirmed != null ||
        parsedRejected != null ||
        parsedCancelled != null ||
        parsedCompleted != null;

    if (hasExplicit) {
      final int sumKnown = (parsedPending ?? 0) +
          (parsedAccepted ?? 0) +
          (parsedConfirmed ?? 0) +
          (parsedRejected ?? 0) +
          (parsedCancelled ?? 0) +
          (parsedCompleted ?? 0);
      final int resolvedAll =
          parsedAll ?? (_parseInt(json['count']) ?? sumKnown);
      return (
        counts: OwnerBookingCounts(
          all: resolvedAll,
          pending: parsedPending ?? 0,
          accepted: parsedAccepted ?? 0,
          confirmed: parsedConfirmed ?? 0,
          rejected: parsedRejected ?? 0,
          cancelled: parsedCancelled ?? 0,
          completed: parsedCompleted ?? 0,
        ),
        hasExplicitBreakdown: true,
      );
    }

    final bool isAllRequest =
        requestedStatus == null ||
        requestedStatus.trim().isEmpty ||
        requestedStatus.trim() == '0';
    if (isAllRequest) {
      final derived = OwnerBookingCounts.fromItems(items);
      return (
        counts: parsedAll != null ? derived.copyWith(all: parsedAll) : derived,
        hasExplicitBreakdown: true,
      );
    }

    final int filteredTotal = _parseInt(json['count']) ?? items.length;
    return (
      counts: const OwnerBookingCounts().copyWithStatusCount(
        requestedStatus,
        filteredTotal,
      ),
      hasExplicitBreakdown: false,
    );
  }
}

/// Single booking request record returned by API `2522` (Owner Booking Requests).
class OwnerBookingItem {
  final String id;
  final String bookingCode;
  final String busId;
  final String busName;
  final String busNumber;
  final String busPhotoUrl;
  final String busCategory;
  final int? vehicleSeats;
  final String acTypeName;
  final bool? isBusVerified;
  final String customerId;
  final String customerName;
  final String customerMobile;
  final String customerEmail;
  final String address;
  final String city;
  final String pincode;
  final String altName;
  final String altMobile;
  final String relationName;
  final String company;
  final String gstin;
  final String tripType;
  final String tripTypeName;
  final String pickup;
  final String destination;
  final String departDate;
  final String returnDate;
  final String pickupTime;
  final int? passengers;
  final String approxKm;
  final String purpose;
  final String purposeName;
  final String notes;
  final String totalAmount;
  final String advanceAmount;
  final String balanceAmount;
  final String paymentStatus;
  final String paymentMethod;
  final String status;
  final String statusName;
  final BookingCancellation? cancellation;
  final Map<String, dynamic> rawJson;

  const OwnerBookingItem({
    required this.id,
    required this.bookingCode,
    required this.busId,
    required this.busName,
    required this.busNumber,
    required this.busPhotoUrl,
    this.busCategory = '',
    this.vehicleSeats,
    this.acTypeName = '',
    this.isBusVerified,
    this.customerId = '',
    required this.customerName,
    required this.customerMobile,
    this.customerEmail = '',
    this.address = '',
    this.city = '',
    this.pincode = '',
    this.altName = '',
    this.altMobile = '',
    this.relationName = '',
    this.company = '',
    this.gstin = '',
    this.tripType = '',
    this.tripTypeName = '',
    required this.pickup,
    required this.destination,
    required this.departDate,
    required this.returnDate,
    this.pickupTime = '',
    this.passengers,
    this.approxKm = '',
    this.purpose = '',
    this.purposeName = '',
    this.notes = '',
    required this.totalAmount,
    required this.advanceAmount,
    required this.balanceAmount,
    required this.paymentStatus,
    this.paymentMethod = '',
    required this.status,
    required this.statusName,
    this.cancellation,
    required this.rawJson,
  });

  String get displayBookingRef => bookingCode.isNotEmpty ? bookingCode : id;

  String get resolvedStatusLabel => normalizeBookingStatusLabel(
        statusCode: status,
        statusName: statusName,
      );

  String get resolvedStatusCode {
    final trimmed = status.trim();
    if (trimmed.isNotEmpty &&
        const ['1', '2', '3', '4', '5', '6'].contains(trimmed)) {
      return trimmed;
    }
    switch (resolvedStatusLabel.trim().toLowerCase()) {
      case 'pending':
      case 'requested':
        return '1';
      case 'accepted':
      case 'approved':
        return '2';
      case 'confirmed':
        return '3';
      case 'rejected':
      case 'declined':
        return '4';
      case 'cancelled':
      case 'canceled':
        return '5';
      case 'completed':
        return '6';
      default:
        return trimmed;
    }
  }

  bool get isPending => resolvedStatusCode == '1';

  String get resolvedTripTypeLabel {
    if (tripTypeName.isNotEmpty) return tripTypeName;
    final fromConfig = OwnerListingDropdownConfig.resolveLabelForId(
      OwnerListingDropdownConfig.tripTypeEntries,
      tripType,
    );
    return fromConfig ?? tripType;
  }

  String get resolvedPurposeLabel {
    if (purposeName.isNotEmpty) return purposeName;
    final fromConfig = OwnerListingDropdownConfig.resolveLabelForId(
      OwnerListingDropdownConfig.tripPurposeEntries,
      purpose,
    );
    return fromConfig ?? purpose;
  }

  String get formattedRoute {
    if (pickup.isNotEmpty && destination.isNotEmpty) {
      return '$pickup → $destination';
    }
    return pickup.isNotEmpty ? pickup : destination;
  }

  String get formattedDateRange {
    if (departDate.isNotEmpty &&
        returnDate.isNotEmpty &&
        returnDate != departDate) {
      return '$departDate → $returnDate';
    }
    return departDate.isNotEmpty ? departDate : returnDate;
  }

  BookingDetailModel toBookingDetailModel() {
    return BookingDetailModel(
      bookingId: id,
      bookingCode: bookingCode,
      busId: busId,
      busName: busName,
      busNumber: busNumber,
      busImage: busPhotoUrl,
      customerId: customerId,
      customerName: customerName,
      customerMobile: customerMobile,
      customerEmail: customerEmail,
      ownerId: '',
      ownerName: '',
      ownerMobile: '',
      tripType: tripType,
      tripTypeName: resolvedTripTypeLabel,
      pickup: pickup,
      destination: destination,
      departDate: departDate,
      returnDate: returnDate,
      pickupTime: pickupTime,
      passengers: passengers,
      approxKm: approxKm,
      purpose: purpose,
      purposeName: resolvedPurposeLabel,
      notes: notes,
      bookingFor: '',
      bookingForName: '',
      address: address,
      city: city,
      pincode: pincode,
      altName: altName,
      altMobile: altMobile,
      relation: '',
      relationName: relationName,
      company: company,
      gstin: gstin,
      totalAmount: totalAmount,
      advanceAmount: advanceAmount,
      balanceAmount: balanceAmount,
      paymentStatus: paymentStatus,
      bookingStatus: status,
      bookingStatusName: statusName,
      cancellation: cancellation,
      rawJson: rawJson,
    );
  }

  factory OwnerBookingItem.fromJson(Map<String, dynamic> json) {
    final rawBus = json['bus'];
    final busMap = rawBus is Map
        ? rawBus.map((k, v) => MapEntry(k.toString(), v))
        : const <String, dynamic>{};
    final rawCust = json['customer'];
    final custMap = rawCust is Map
        ? rawCust.map((k, v) => MapEntry(k.toString(), v))
        : const <String, dynamic>{};

    bool? parseOptionalVerification() {
      final rawFlag = json['is_verified'] ??
          json['verified'] ??
          json['doc_verified'] ??
          busMap['is_verified'] ??
          busMap['verified'] ??
          busMap['doc_verified'];
      if (rawFlag == null) return null;
      if (rawFlag is bool) return rawFlag;
      if (rawFlag is num) return rawFlag == 1;
      final normalized = rawFlag.toString().trim().toLowerCase();
      if (normalized.isEmpty || normalized == 'null') return null;
      if (normalized == '1' || normalized == 'true' || normalized == 'verified') {
        return true;
      }
      if (normalized == '0' || normalized == 'false') {
        return false;
      }
      return null;
    }

    return OwnerBookingItem(
      id: _parseSafeString(json['id'] ?? json['booking_id']),
      bookingCode: _parseSafeString(json['booking_code'] ?? json['code']),
      busId: _parseSafeString(json['bus_id'] ?? busMap['id']),
      busName: _parseSafeString(
        json['bus_name'] ?? busMap['bus_name'] ?? busMap['name'],
      ),
      busNumber: _parseSafeString(
        json['bus_number'] ?? json['reg_number'] ?? busMap['bus_number'],
      ),
      busPhotoUrl: ApiConfig.resolveMediaUrl(
        _parseSafeString(
          json['cover_photo'] ??
              json['bus_photo'] ??
              json['bus_image'] ??
              json['image'] ??
              busMap['cover_photo'] ??
              busMap['image'],
        ),
      ),
      busCategory: _parseSafeString(
        json['category_name'] ??
            json['bus_category_name'] ??
            json['vehicle_category'] ??
            busMap['category_name'],
      ),
      vehicleSeats: _parseInt(
        json['seats'] ??
            json['total_seats'] ??
            json['seating_capacity'] ??
            busMap['seats'] ??
            busMap['seating_capacity'],
      ),
      acTypeName: _parseSafeString(
        json['ac_type_name'] ??
            json['ac_type'] ??
            busMap['ac_type_name'] ??
            busMap['ac_type'],
      ),
      isBusVerified: parseOptionalVerification(),
      customerId: _parseSafeString(json['customer_id'] ?? custMap['id']),
      customerName: _parseSafeString(
        json['customer_name'] ?? json['cus_name'] ?? custMap['name'],
      ),
      customerMobile: _parseSafeString(
        json['customer_mobile'] ??
            json['cus_mobile'] ??
            json['mobile'] ??
            custMap['mobile'],
      ),
      customerEmail: _parseSafeString(
        json['customer_email'] ?? json['email'] ?? custMap['email'],
      ),
      address: _parseSafeString(json['address']),
      city: _parseSafeString(json['city']),
      pincode: _parseSafeString(json['pincode']),
      altName: _parseSafeString(json['alt_name']),
      altMobile: _parseSafeString(json['alt_mobile']),
      relationName: _parseSafeString(
        json['relation_name'] ?? json['relation'],
      ),
      company: _parseSafeString(json['company']),
      gstin: _parseSafeString(json['gstin']),
      tripType: _parseSafeString(json['trip_type']),
      tripTypeName: _parseSafeString(json['trip_type_name']),
      pickup: _parseSafeString(json['pickup'] ?? json['pickup_location']),
      destination: _parseSafeString(
        json['destination'] ?? json['drop_location'],
      ),
      departDate: _parseSafeString(
        json['depart_date'] ?? json['departure_date'],
      ),
      returnDate: _parseSafeString(json['return_date']),
      pickupTime: _parseSafeString(json['pickup_time']),
      passengers: _parseInt(json['passengers'] ?? json['passenger_count']),
      approxKm: _parseSafeString(json['approx_km']),
      purpose: _parseSafeString(json['purpose'] ?? json['trip_purpose']),
      purposeName: _parseSafeString(
        json['purpose_name'] ?? json['trip_purpose_name'],
      ),
      notes: _parseSafeString(json['notes']),
      totalAmount: _normalizeAmountText(json['total_amount']),
      advanceAmount: _normalizeAmountText(json['advance_amount']),
      balanceAmount: _normalizeAmountText(json['balance_amount']),
      paymentStatus: _parseSafeString(json['payment_status']),
      paymentMethod: _parseSafeString(
        json['payment_method'] ?? json['payment_mode'] ?? json['payment_type'],
      ),
      status: _parseSafeString(json['booking_status'] ?? json['status']),
      statusName: _parseSafeString(
        json['booking_status_name'] ?? json['status_name'],
      ),
      cancellation: BookingCancellation.maybeFromMap(json),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

/// Response wrapper for Owner Booking Requests API (`type: 2522`).
class OwnerBookingListResponseModel {
  final bool error;
  final String errorMsg;
  final int count;
  final OwnerBookingCounts counts;
  final bool hasExplicitCounts;
  final List<OwnerBookingItem> data;
  final Map<String, dynamic> rawJson;

  const OwnerBookingListResponseModel({
    required this.error,
    required this.errorMsg,
    required this.count,
    required this.counts,
    required this.hasExplicitCounts,
    required this.data,
    required this.rawJson,
  });

  bool get isSuccess => !error;

  factory OwnerBookingListResponseModel.fromJson(
    Map<String, dynamic> json, {
    String? requestedStatus,
  }) {
    final List<OwnerBookingItem> items = <OwnerBookingItem>[];
    dynamic rawList = json['data'];
    if (rawList is Map) {
      rawList = rawList['bookings'] ??
          rawList['list'] ??
          rawList['items'] ??
          rawList['data'];
    } else if (rawList == null && json['bookings'] is List) {
      rawList = json['bookings'];
    }
    if (rawList is List) {
      for (final rawEntry in rawList) {
        if (rawEntry is Map) {
          final map = rawEntry.map((k, v) => MapEntry(k.toString(), v));
          final item = OwnerBookingItem.fromJson(map);
          if (item.id.isNotEmpty || item.bookingCode.isNotEmpty) {
            items.add(item);
          }
        }
      }
    }

    final parsedCounts = OwnerBookingCounts.parseFromJson(
      json,
      items,
      requestedStatus: requestedStatus,
    );

    return OwnerBookingListResponseModel(
      error: _parseBool(json['error']),
      errorMsg: _parseSafeString(
        json['error_msg'] ?? json['message'] ?? json['msg'],
      ),
      count: _parseInt(json['count']) ?? items.length,
      counts: parsedCounts.counts,
      hasExplicitCounts: parsedCounts.hasExplicitBreakdown,
      data: List<OwnerBookingItem>.unmodifiable(items),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

/// Response wrapper for Owner Accept / Decline Booking API (`type: 2523`).
class BookingDecisionResponseModel {
  final bool error;
  final String errorMsg;
  final String bookingId;
  final String bookingCode;
  final String status;
  final String statusName;
  final BookingCancellation? cancellation;
  final Map<String, dynamic> rawJson;

  const BookingDecisionResponseModel({
    required this.error,
    required this.errorMsg,
    required this.bookingId,
    required this.bookingCode,
    required this.status,
    required this.statusName,
    this.cancellation,
    required this.rawJson,
  });

  bool get isSuccess => !error;

  String get resolvedStatusLabel => normalizeBookingStatusLabel(
        statusCode: status,
        statusName: statusName,
      );

  factory BookingDecisionResponseModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final dataMap = rawData is Map
        ? rawData.map((k, v) => MapEntry(k.toString(), v))
        : const <String, dynamic>{};

    return BookingDecisionResponseModel(
      error: _parseBool(json['error']),
      errorMsg: _parseSafeString(
        json['error_msg'] ?? json['message'] ?? json['msg'],
      ),
      bookingId: _parseSafeString(
        dataMap['id'] ?? dataMap['booking_id'] ?? json['id'] ?? json['booking_id'],
      ),
      bookingCode: _parseSafeString(
        dataMap['booking_code'] ?? json['booking_code'],
      ),
      status: _parseSafeString(
        dataMap['booking_status'] ??
            dataMap['status'] ??
            json['booking_status'] ??
            json['status'],
      ),
      statusName: _parseSafeString(
        dataMap['booking_status_name'] ??
            dataMap['status_name'] ??
            json['booking_status_name'] ??
            json['status_name'],
      ),
      cancellation: BookingCancellation.maybeFromMap(dataMap) ??
          BookingCancellation.maybeFromMap(json),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

/// Response wrapper for Customer Cancel Booking API (`type: 2524`).
class CustomerCancelBookingResponseModel {
  final bool error;
  final String errorMsg;
  final String status;
  final String statusName;
  final BookingCancellation? cancellation;
  final Map<String, dynamic> rawJson;

  const CustomerCancelBookingResponseModel({
    required this.error,
    required this.errorMsg,
    required this.status,
    required this.statusName,
    this.cancellation,
    required this.rawJson,
  });

  bool get isSuccess => !error;

  String get resolvedStatusLabel => normalizeBookingStatusLabel(
        statusCode: status,
        statusName: statusName,
      );

  factory CustomerCancelBookingResponseModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final rawData = json['data'];
    final dataMap = rawData is Map
        ? rawData.map((k, v) => MapEntry(k.toString(), v))
        : const <String, dynamic>{};

    return CustomerCancelBookingResponseModel(
      error: _parseBool(json['error']),
      errorMsg: _parseSafeString(
        json['error_msg'] ?? json['message'] ?? json['msg'],
      ),
      status: _parseSafeString(
        dataMap['booking_status'] ??
            dataMap['status'] ??
            json['booking_status'] ??
            json['status'],
      ),
      statusName: _parseSafeString(
        dataMap['booking_status_name'] ??
            dataMap['status_name'] ??
            json['booking_status_name'] ??
            json['status_name'],
      ),
      cancellation: BookingCancellation.maybeFromMap(dataMap) ??
          BookingCancellation.maybeFromMap(json),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

/// Response wrapper for Customer Mark 20% Advance Paid API (`type: 2525`).
class CustomerAdvancePaymentResponseModel {
  final bool error;
  final String errorMsg;
  final String bookingId;
  final String bookingCode;
  final String status;
  final String statusName;
  final String paymentStatus;
  final String paymentMethod;
  final String paymentMethodName;
  final String advanceAmount;
  final String balanceAmount;
  final String totalAmount;
  final String transactionId;
  final Map<String, dynamic> rawJson;

  const CustomerAdvancePaymentResponseModel({
    required this.error,
    required this.errorMsg,
    required this.bookingId,
    required this.bookingCode,
    required this.status,
    required this.statusName,
    required this.paymentStatus,
    required this.paymentMethod,
    required this.paymentMethodName,
    required this.advanceAmount,
    required this.balanceAmount,
    required this.totalAmount,
    required this.transactionId,
    required this.rawJson,
  });

  bool get isSuccess => !error;

  String get resolvedStatusLabel => normalizeBookingStatusLabel(
        statusCode: status,
        statusName: statusName,
      );

  String get resolvedPaymentStatusLabel =>
      formatBookingDisplayPaymentStatus(paymentStatus);

  String get resolvedPaymentMethodLabel {
    if (paymentMethodName.isNotEmpty) return paymentMethodName;
    return OwnerListingDropdownConfig.resolvePaymentMethodLabel(
          paymentMethod,
        ) ??
        paymentMethod;
  }

  factory CustomerAdvancePaymentResponseModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final rawData = json['data'];
    final dataMap = rawData is Map
        ? rawData.map((k, v) => MapEntry(k.toString(), v))
        : const <String, dynamic>{};

    return CustomerAdvancePaymentResponseModel(
      error: _parseBool(json['error']),
      errorMsg: _parseSafeString(
        json['error_msg'] ?? json['message'] ?? json['msg'],
      ),
      bookingId: _parseSafeString(
        dataMap['id'] ?? dataMap['booking_id'] ?? json['id'] ?? json['booking_id'],
      ),
      bookingCode: _parseSafeString(
        dataMap['booking_code'] ?? json['booking_code'],
      ),
      status: _parseSafeString(
        dataMap['booking_status'] ??
            dataMap['status'] ??
            json['booking_status'] ??
            json['status'],
      ),
      statusName: _parseSafeString(
        dataMap['booking_status_name'] ??
            dataMap['status_name'] ??
            json['booking_status_name'] ??
            json['status_name'],
      ),
      paymentStatus: _parseSafeString(
        dataMap['payment_status'] ?? json['payment_status'],
      ),
      paymentMethod: _parseSafeString(
        dataMap['payment_method'] ??
            dataMap['payment_mode'] ??
            json['payment_method'] ??
            json['payment_mode'],
      ),
      paymentMethodName: _parseSafeString(
        dataMap['payment_method_name'] ??
            dataMap['payment_mode_name'] ??
            json['payment_method_name'] ??
            json['payment_mode_name'],
      ),
      advanceAmount: _normalizeAmountText(
        dataMap['advance_amount'] ?? json['advance_amount'],
      ),
      balanceAmount: _normalizeAmountText(
        dataMap['balance_amount'] ?? json['balance_amount'],
      ),
      totalAmount: _normalizeAmountText(
        dataMap['total_amount'] ?? json['total_amount'],
      ),
      transactionId: _parseSafeString(
        dataMap['transaction_id'] ??
            dataMap['txn_id'] ??
            dataMap['payment_ref'] ??
            json['transaction_id'] ??
            json['txn_id'] ??
            json['payment_ref'],
      ),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

