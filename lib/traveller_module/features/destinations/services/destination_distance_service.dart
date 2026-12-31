/// Availability status for pincode-based destination distance calculation.
enum DestinationDistanceStatus {
  available,
  invalidCustomerPincode,
  invalidDestinationPincode,
  sourceUnavailable,
}

/// Result returned by [DestinationDistanceService] without fabricating
/// distances when inputs or approved data sources are absent.
class DestinationDistanceResult {
  final DestinationDistanceStatus status;
  final int? approximateKm;
  final String? sourceLabel;

  const DestinationDistanceResult({
    required this.status,
    this.approximateKm,
    this.sourceLabel,
  });

  bool get isAvailable =>
      status == DestinationDistanceStatus.available &&
      approximateKm != null &&
      approximateKm! > 0;

  /// User-facing label placed below destination imagery.
  String get displayText {
    if (isAvailable) {
      return 'Approx. $approximateKm km from your location';
    }
    return 'Distance unavailable';
  }
}

/// Contract for an approved pincode-to-pincode distance provider
/// (for example, a verified TRUE BUS backend endpoint or approved Maps API).
abstract class PincodeDistanceDataSource {
  const PincodeDistanceDataSource();

  /// Returns the approximate distance in kilometres between [originPincode]
  /// and [destinationPincode], or `null` when unavailable.
  int? lookupApproximateDistanceKm({
    required String originPincode,
    required String destinationPincode,
  });
}

/// Calculates approximate destination distance strictly from verified customer
/// and destination Indian pincodes via an injected [PincodeDistanceDataSource].
///
/// Missing backend/postal datasets result cleanly in
/// [DestinationDistanceStatus.sourceUnavailable] rather than estimated,
/// numeric-difference, or latitude/longitude calculations.
class DestinationDistanceService {
  static final RegExp _indianPincodePattern = RegExp(r'^[1-9]\d{5}$');

  final PincodeDistanceDataSource? _dataSource;

  const DestinationDistanceService({PincodeDistanceDataSource? dataSource})
      : _dataSource = dataSource;

  bool get hasApprovedDataSource => _dataSource != null;

  /// Validates that [rawPincode] is a trimmed 6-digit Indian pincode.
  static bool isValidIndianPincode(String? rawPincode) {
    final trimmed = rawPincode?.trim() ?? '';
    return _indianPincodePattern.hasMatch(trimmed);
  }

  /// Resolves approximate distance between [customerPincode] and
  /// [destinationPincode].
  DestinationDistanceResult calculateApproximateDistance({
    required String? customerPincode,
    required String? destinationPincode,
  }) {
    final normalizedCustomer = customerPincode?.trim() ?? '';
    if (!isValidIndianPincode(normalizedCustomer)) {
      return const DestinationDistanceResult(
        status: DestinationDistanceStatus.invalidCustomerPincode,
      );
    }

    final normalizedDestination = destinationPincode?.trim() ?? '';
    if (!isValidIndianPincode(normalizedDestination)) {
      return const DestinationDistanceResult(
        status: DestinationDistanceStatus.invalidDestinationPincode,
      );
    }

    final source = _dataSource;
    if (source == null) {
      return const DestinationDistanceResult(
        status: DestinationDistanceStatus.sourceUnavailable,
      );
    }

    final distanceKm = source.lookupApproximateDistanceKm(
      originPincode: normalizedCustomer,
      destinationPincode: normalizedDestination,
    );
    if (distanceKm == null || distanceKm <= 0) {
      return const DestinationDistanceResult(
        status: DestinationDistanceStatus.sourceUnavailable,
      );
    }

    return DestinationDistanceResult(
      status: DestinationDistanceStatus.available,
      approximateKm: distanceKm,
    );
  }
}

