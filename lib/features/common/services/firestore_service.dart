import 'dart:async';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';

/// Data Model for Vehicles in Tamil Nadu
class VehicleModel {
  final String id;
  final String ownerId;
  final String name;
  final String category;
  final int capacity;
  final List<String> serviceDistricts;
  final List<String> tripTypes;
  final List<String> amenities;
  final String indicativeRate;
  final String status; // 'draft' | 'under_review' | 'approved' | 'rejected' | 'paused'
  final String verificationBadge; // 'Verified Documents' | 'Verification Pending' | 'Under Review' | 'Rejected'
  final String imageUrl;
  final int createdAt;

  const VehicleModel({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.category,
    required this.capacity,
    required this.serviceDistricts,
    required this.tripTypes,
    required this.amenities,
    required this.indicativeRate,
    required this.status,
    required this.verificationBadge,
    required this.imageUrl,
    required this.createdAt,
  });

  factory VehicleModel.fromFirestore(Map<String, dynamic> data, String id) {
    return VehicleModel(
      id: id,
      ownerId: data['owner_id']?.toString() ?? '',
      name: data['name']?.toString() ?? 'Travel Vehicle',
      category: data['category']?.toString() ?? 'Van',
      capacity: (data['capacity'] as num?)?.toInt() ?? 12,
      serviceDistricts: List<String>.from(data['service_districts'] ?? []),
      tripTypes: List<String>.from(data['trip_types'] ?? ['Local', 'Outstation']),
      amenities: List<String>.from(data['amenities'] ?? []),
      indicativeRate: data['indicative_rate']?.toString() ?? '₹22/km',
      status: data['status']?.toString() ?? 'approved',
      verificationBadge:
          data['verification_badge']?.toString() ?? 'Verified Documents',
      imageUrl: data['image_url']?.toString() ??
          'https://images.unsplash.com/photo-1544620347-c4fd4a3d5957',
      createdAt: (data['created_at'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'owner_id': ownerId,
      'name': name,
      'category': category,
      'capacity': capacity,
      'service_districts': serviceDistricts,
      'trip_types': tripTypes,
      'amenities': amenities,
      'indicative_rate': indicativeRate,
      'status': status,
      'verification_badge': verificationBadge,
      'image_url': imageUrl,
      'created_at': createdAt,
    };
  }
}

/// Data Model for Traveller Enquiries (Strictly Enquiry-Only)
class EnquiryModel {
  final String id;
  final String vehicleId;
  final String vehicleName;
  final String travellerId;
  final String travellerName;
  final String travellerPhone;
  final String ownerId;
  final String pickupLocation;
  final String destination;
  final String tripDate;
  final int passengerCount;
  final String tripType;
  final String message;
  final String status; // 'awaiting_response' | 'responded' | 'contacted' | 'closed'
  final int createdAt;
  final CustomerVehicleModel? vehicle;

  const EnquiryModel({
    required this.id,
    required this.vehicleId,
    required this.vehicleName,
    required this.travellerId,
    required this.travellerName,
    required this.travellerPhone,
    required this.ownerId,
    required this.pickupLocation,
    required this.destination,
    required this.tripDate,
    required this.passengerCount,
    required this.tripType,
    required this.message,
    required this.status,
    required this.createdAt,
    this.vehicle,
  });

  factory EnquiryModel.fromFirestore(Map<String, dynamic> data, String id) {
    final rawVehicle = data['vehicle'];
    final CustomerVehicleModel? linkedVehicle = rawVehicle is Map
        ? CustomerVehicleModel.fromMap(
            rawVehicle.map((k, v) => MapEntry(k.toString(), v)),
          )
        : null;
    return EnquiryModel(
      id: id,
      vehicleId: data['vehicle_id']?.toString() ?? '',
      vehicleName: data['vehicle_name']?.toString() ?? 'Travel Vehicle',
      travellerId: data['traveller_id']?.toString() ?? '',
      travellerName: data['traveller_name']?.toString() ?? 'Traveller',
      travellerPhone: data['traveller_phone']?.toString() ?? '',
      ownerId: data['owner_id']?.toString() ?? '',
      pickupLocation: data['pickup_location']?.toString() ?? 'Tamil Nadu',
      destination: data['destination']?.toString() ?? 'Outstation',
      tripDate: data['trip_date']?.toString() ?? 'Flexible',
      passengerCount: (data['passenger_count'] as num?)?.toInt() ?? 4,
      tripType: data['trip_type']?.toString() ?? 'Round Trip',
      message: data['message']?.toString() ?? '',
      status: data['status']?.toString() ?? 'awaiting_response',
      createdAt: (data['created_at'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
      vehicle: linkedVehicle,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'vehicle_id': vehicleId,
      'vehicle_name': vehicleName,
      'traveller_id': travellerId,
      'traveller_name': travellerName,
      'traveller_phone': travellerPhone,
      'owner_id': ownerId,
      'pickup_location': pickupLocation,
      'destination': destination,
      'trip_date': tripDate,
      'passenger_count': passengerCount,
      'trip_type': tripType,
      'message': message,
      'status': status,
      'created_at': createdAt,
    };
  }
}

/// Central Local Data Service handling Streams and Writes (without Firebase dependency)
class FirestoreService {
  static String get currentUserId => 'guest_user_tamilnadu';

  // -------------------------------------------------------------
  // VEHICLES
  // -------------------------------------------------------------

  /// Stream of approved vehicles with fallback to sample Tamil Nadu fleet
  static Stream<List<VehicleModel>> getApprovedVehiclesStream({
    String? category,
    String? district,
    bool verifiedOnly = false,
  }) {
    return Stream.value(
      _getSampleVehicles(
        category: category,
        district: district,
        verifiedOnly: verifiedOnly,
      ),
    );
  }

  static List<VehicleModel>? _ownerVehiclesCache;
  static List<EnquiryModel>? _ownerEnquiriesCache;
  static final StreamController<List<VehicleModel>> _ownerVehiclesController =
      StreamController<List<VehicleModel>>.broadcast();
  static final StreamController<List<EnquiryModel>> _ownerEnquiriesController =
      StreamController<List<EnquiryModel>>.broadcast();

  static List<VehicleModel> _ensureOwnerVehiclesCache() {
    return _ownerVehiclesCache ??= List<VehicleModel>.from(
      _getSampleOwnerVehicles(currentUserId),
    );
  }

  static List<EnquiryModel> _ensureOwnerEnquiriesCache() {
    return _ownerEnquiriesCache ??= List<EnquiryModel>.from(
      _getSampleOwnerIncomingEnquiries(currentUserId),
    );
  }

  static void resetMockState() {
    _ownerVehiclesCache = null;
    _ownerEnquiriesCache = null;
  }

  /// Stream of owner's vehicles
  static Stream<List<VehicleModel>> getOwnerVehiclesStream() async* {
    yield List<VehicleModel>.unmodifiable(_ensureOwnerVehiclesCache());
    yield* _ownerVehiclesController.stream;
  }

  /// Synchronously records a newly submitted Owner vehicle into the local
  /// Owner fleet cache with `'under_review'` status and `'Verification Pending'`
  /// badge. Customer Support must manually approve the vehicle in the backend
  /// database before it becomes visible to customers.
  static VehicleModel addSubmittedOwnerListing({
    required String name,
    required String category,
    required int capacity,
    required List<String> serviceDistricts,
    required List<String> tripTypes,
    required List<String> amenities,
    String indicativeRate = 'Pending Quote',
    String? imageUrl,
  }) {
    final list = _ensureOwnerVehiclesCache();
    final trimmedImage = (imageUrl ?? '').trim();
    final newVehicle = VehicleModel(
      id: 'veh_owner_${DateTime.now().millisecondsSinceEpoch % 100000}',
      ownerId: currentUserId,
      name: name.trim(),
      category: category.trim(),
      capacity: capacity,
      serviceDistricts: List<String>.unmodifiable(serviceDistricts),
      tripTypes: List<String>.unmodifiable(tripTypes),
      amenities: List<String>.unmodifiable(amenities),
      indicativeRate: indicativeRate.trim().isEmpty
          ? 'Pending Quote'
          : indicativeRate.trim(),
      status: 'under_review',
      verificationBadge: 'Verification Pending',
      imageUrl: trimmedImage.isNotEmpty
          ? trimmedImage
          : 'Assets/loginscreen_Assets/onbording_image_2.png',
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    list.insert(0, newVehicle);
    _ownerVehiclesController.add(List<VehicleModel>.unmodifiable(list));
    return newVehicle;
  }

  /// Create new vehicle listing
  static Future<void> createVehicleListing({
    required String name,
    required String category,
    required int capacity,
    required List<String> serviceDistricts,
    required List<String> tripTypes,
    required List<String> amenities,
    required String indicativeRate,
    String? imageUrl,
  }) async {
    // Local in-memory mock completion (backend API pending)
    await Future.delayed(const Duration(milliseconds: 200));
    addSubmittedOwnerListing(
      name: name,
      category: category,
      capacity: capacity,
      serviceDistricts: serviceDistricts,
      tripTypes: tripTypes,
      amenities: amenities,
      indicativeRate: indicativeRate,
      imageUrl: imageUrl,
    );
  }

  /// Update an existing vehicle listing locally in mock state (backend API pending)
  static Future<void> updateVehicleListing({
    required String vehicleId,
    required String name,
    required String category,
    required int capacity,
    required List<String> serviceDistricts,
    required List<String> tripTypes,
    required List<String> amenities,
    required String indicativeRate,
  }) async {
    await Future.delayed(const Duration(milliseconds: 120));
    final list = _ensureOwnerVehiclesCache();
    final idx = list.indexWhere((v) => v.id == vehicleId);
    if (idx == -1) return;
    final old = list[idx];
    list[idx] = VehicleModel(
      id: old.id,
      ownerId: old.ownerId,
      name: name.trim(),
      category: category.trim(),
      capacity: capacity,
      serviceDistricts: List<String>.unmodifiable(serviceDistricts),
      tripTypes: List<String>.unmodifiable(tripTypes),
      amenities: List<String>.unmodifiable(amenities),
      indicativeRate: indicativeRate.trim(),
      status: old.status,
      verificationBadge: old.verificationBadge,
      imageUrl: old.imageUrl,
      createdAt: old.createdAt,
    );
    _ownerVehiclesController.add(List<VehicleModel>.unmodifiable(list));
  }

  /// Toggle vehicle active / paused status locally in mock state
  static Future<void> toggleVehicleStatus(
      String vehicleId, String currentStatus) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final list = _ensureOwnerVehiclesCache();
    final idx = list.indexWhere((v) => v.id == vehicleId);
    if (idx == -1) return;
    final old = list[idx];
    final nextStatus = currentStatus == 'paused' ? 'approved' : 'paused';
    list[idx] = VehicleModel(
      id: old.id,
      ownerId: old.ownerId,
      name: old.name,
      category: old.category,
      capacity: old.capacity,
      serviceDistricts: old.serviceDistricts,
      tripTypes: old.tripTypes,
      amenities: old.amenities,
      indicativeRate: old.indicativeRate,
      status: nextStatus,
      verificationBadge: old.verificationBadge,
      imageUrl: old.imageUrl,
      createdAt: old.createdAt,
    );
    _ownerVehiclesController.add(List<VehicleModel>.unmodifiable(list));
  }

  // -------------------------------------------------------------
  // ENQUIRIES (Traveller tracking & Owner incoming)
  // -------------------------------------------------------------

  /// Stream of enquiries for the traveller
  static Stream<List<EnquiryModel>> getTravellerEnquiriesStream() {
    return Stream.value(_getSampleTravellerEnquiries(currentUserId));
  }

  /// Stream of incoming enquiries for the owner
  static Stream<List<EnquiryModel>> getOwnerIncomingEnquiriesStream() async* {
    yield List<EnquiryModel>.unmodifiable(_ensureOwnerEnquiriesCache());
    yield* _ownerEnquiriesController.stream;
  }

  /// Send a new enquiry from traveller to vehicle owner
  static Future<void> submitEnquiry({
    required String vehicleId,
    required String vehicleName,
    required String ownerId,
    required String pickupLocation,
    required String destination,
    required String tripDate,
    required int passengerCount,
    required String tripType,
    required String message,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
  }

  /// Update enquiry status (e.g. 'responded', 'closed')
  static Future<void> updateEnquiryStatus(
      String enquiryId, String newStatus) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final list = _ensureOwnerEnquiriesCache();
    final idx = list.indexWhere((e) => e.id == enquiryId);
    if (idx == -1) return;
    final old = list[idx];
    list[idx] = EnquiryModel(
      id: old.id,
      vehicleId: old.vehicleId,
      vehicleName: old.vehicleName,
      travellerId: old.travellerId,
      travellerName: old.travellerName,
      travellerPhone: old.travellerPhone,
      ownerId: old.ownerId,
      pickupLocation: old.pickupLocation,
      destination: old.destination,
      tripDate: old.tripDate,
      passengerCount: old.passengerCount,
      tripType: old.tripType,
      message: old.message,
      status: newStatus,
      createdAt: old.createdAt,
      vehicle: old.vehicle,
    );
    _ownerEnquiriesController.add(List<EnquiryModel>.unmodifiable(list));
  }

  // -------------------------------------------------------------
  // SAMPLE DATA HELPERS (Ensures rich, instant Tamil Nadu UX)
  // -------------------------------------------------------------

  static List<VehicleModel> _getSampleVehicles({
    String? category,
    String? district,
    bool verifiedOnly = false,
  }) {
    final list = [
      const VehicleModel(
        id: 'veh_001',
        ownerId: 'owner_cbe_01',
        name: 'Force Urbania 12 Seater Luxury',
        category: 'Tempo Traveller',
        capacity: 12,
        serviceDistricts: ['Coimbatore', 'Ooty', 'Tiruppur', 'Madurai'],
        tripTypes: ['Local', 'Outstation'],
        amenities: ['AC', 'Pushback Seats', 'Audio System', 'USB Charging'],
        indicativeRate: '₹22/km (Confirm quote with owner)',
        status: 'approved',
        verificationBadge: 'Verified Documents',
        imageUrl: 'Assets/loginscreen_Assets/onbording_image_2.png',
        createdAt: 1729900000,
      ),
      const VehicleModel(
        id: 'veh_002',
        ownerId: 'owner_chn_02',
        name: 'Ashok Leyland 45 Seater AC Sleeper',
        category: 'Tour Bus',
        capacity: 45,
        serviceDistricts: ['Chennai', 'Kanchipuram', 'Vellore', 'Trichy'],
        tripTypes: ['Outstation'],
        amenities: ['AC', 'Air Suspension', 'LED TV', 'Individual Charging'],
        indicativeRate: '₹55/km (Confirm quote with owner)',
        status: 'approved',
        verificationBadge: 'Verified Documents',
        imageUrl: 'Assets/loginscreen_Assets/onbording_image_1.png',
        createdAt: 1729910000,
      ),
      const VehicleModel(
        id: 'veh_003',
        ownerId: 'owner_mdu_03',
        name: 'Innova Crysta 7 Seater Captain Seats',
        category: 'Car',
        capacity: 7,
        serviceDistricts: ['Madurai', 'Dindigul', 'Rameshwaram', 'Kanyakumari'],
        tripTypes: ['Local', 'Outstation'],
        amenities: ['Dual AC', 'Pushback Seats', 'Luggage Carrier'],
        indicativeRate: '₹16/km (Confirm quote with owner)',
        status: 'approved',
        verificationBadge: 'Verified Documents',
        imageUrl: 'Assets/loginscreen_Assets/onbording_image_3.png',
        createdAt: 1729920000,
      ),
      const VehicleModel(
        id: 'veh_004',
        ownerId: 'owner_slm_04',
        name: 'Force Traveller 17 Seater Executive',
        category: 'Tempo Traveller',
        capacity: 17,
        serviceDistricts: ['Salem', 'Namakkal', 'Yercaud', 'Erode'],
        tripTypes: ['Local', 'Outstation'],
        amenities: ['AC', 'High Roof', 'Music System'],
        indicativeRate: '₹26/km (Confirm quote with owner)',
        status: 'approved',
        verificationBadge: 'Verified Documents',
        imageUrl: 'Assets/loginscreen_Assets/onbording_image_2.png',
        createdAt: 1729930000,
      ),
      const VehicleModel(
        id: 'veh_005',
        ownerId: 'owner_cbe_01',
        name: 'SML Isuzu 24 Seater Mini Bus',
        category: 'Mini Bus',
        capacity: 24,
        serviceDistricts: ['Coimbatore', 'Pollachi', 'Valparai'],
        tripTypes: ['Local', 'Outstation'],
        amenities: ['Air Suspension', 'Comfort Seats', 'Audio System'],
        indicativeRate: '₹34/km (Confirm quote with owner)',
        status: 'under_review',
        verificationBadge: 'Verification Pending',
        imageUrl: 'Assets/loginscreen_Assets/onbording_image_1.png',
        createdAt: 1729940000,
      ),
    ];

    return list.where((v) {
      // Customer discovery must only expose admin-approved & document-verified vehicles.
      if (v.status != 'approved' ||
          v.verificationBadge != 'Verified Documents') {
        return false;
      }
      if (category != null && category != 'All' && v.category != category) {
        return false;
      }
      if (district != null &&
          district != 'All Districts' &&
          !v.serviceDistricts.contains(district)) {
        return false;
      }
      return true;
    }).toList();
  }

  static List<VehicleModel> _getSampleOwnerVehicles(String uid) {
    return [
      VehicleModel(
        id: 'veh_owner_01',
        ownerId: uid,
        name: 'Force Urbania 12 Seater Luxury',
        category: 'Tempo Traveller',
        capacity: 12,
        serviceDistricts: const ['Coimbatore', 'Ooty', 'Tiruppur'],
        tripTypes: const ['Local', 'Outstation'],
        amenities: const ['AC', 'Pushback Seats', 'USB Charging'],
        indicativeRate: '₹22/km',
        status: 'approved',
        verificationBadge: 'Verified Documents',
        imageUrl: 'Assets/loginscreen_Assets/onbording_image_2.png',
        createdAt: 1729900000,
      ),
      VehicleModel(
        id: 'veh_owner_02',
        ownerId: uid,
        name: 'Innova Crysta 7 Seater Captain',
        category: 'Car',
        capacity: 7,
        serviceDistricts: const ['Coimbatore', 'Madurai'],
        tripTypes: const ['Local', 'Outstation'],
        amenities: const ['Dual AC', 'Pushback Seats'],
        indicativeRate: '₹16/km',
        status: 'under_review',
        verificationBadge: 'Verification Pending',
        imageUrl: 'Assets/loginscreen_Assets/onbording_image_3.png',
        createdAt: 1729920000,
      ),
    ];
  }

  static List<EnquiryModel> _getSampleTravellerEnquiries(String uid) {
    return [
      EnquiryModel(
        id: 'enq_001',
        vehicleId: 'veh_001',
        vehicleName: 'Force Urbania 12 Seater Luxury',
        travellerId: uid,
        travellerName: 'Tamilselvan',
        travellerPhone: '+91 98765 43210',
        ownerId: 'owner_cbe_01',
        pickupLocation: 'Coimbatore',
        destination: 'Ooty (3 Days Trip)',
        tripDate: '12 Nov 2026',
        passengerCount: 10,
        tripType: 'Round Trip',
        message: 'Looking for vehicle with luggage space for family.',
        status: 'responded',
        createdAt: 1729930000,
      ),
      EnquiryModel(
        id: 'enq_002',
        vehicleId: 'veh_002',
        vehicleName: 'Ashok Leyland 45 Seater AC Sleeper',
        travellerId: uid,
        travellerName: 'Tamilselvan',
        travellerPhone: '+91 98765 43210',
        ownerId: 'owner_chn_02',
        pickupLocation: 'Chennai',
        destination: 'Kodaikanal Tour',
        tripDate: '24 Nov 2026',
        passengerCount: 42,
        tripType: 'Round Trip',
        message: 'College industrial visit tour package enquiry.',
        status: 'awaiting_response',
        createdAt: 1729940000,
      ),
      EnquiryModel(
        id: 'enq_003',
        vehicleId: 'veh_003',
        vehicleName: 'Innova Crysta 7 Seater Captain Seats',
        travellerId: uid,
        travellerName: 'Tamilselvan',
        travellerPhone: '+91 98765 43210',
        ownerId: 'owner_mdu_03',
        pickupLocation: 'Madurai',
        destination: 'Rameshwaram Temple',
        tripDate: '02 Nov 2026',
        passengerCount: 6,
        tripType: 'One Way',
        message: 'Temple visit with elderly parents.',
        status: 'contacted',
        createdAt: 1729910000,
      ),
    ];
  }

  static List<EnquiryModel> _getSampleOwnerIncomingEnquiries(String uid) {
    return [
      EnquiryModel(
        id: 'enq_in_001',
        vehicleId: 'veh_owner_01',
        vehicleName: 'Force Urbania 12 Seater Luxury',
        travellerId: 'traveller_ram',
        travellerName: 'Ramesh Kumar',
        travellerPhone: '+91 94432 11000',
        ownerId: uid,
        pickupLocation: 'Tiruppur',
        destination: 'Munnar Hill Tour',
        tripDate: '15 Nov 2026',
        passengerCount: 11,
        tripType: 'Round Trip',
        message: 'Need AC tempo traveller for 3 days Munnar sightseeing.',
        status: 'awaiting_response',
        createdAt: 1729950000,
      ),
      EnquiryModel(
        id: 'enq_in_002',
        vehicleId: 'veh_owner_01',
        vehicleName: 'Force Urbania 12 Seater Luxury',
        travellerId: 'traveller_anitha',
        travellerName: 'Anitha S.',
        travellerPhone: '+91 97890 22334',
        ownerId: uid,
        pickupLocation: 'Coimbatore Airport',
        destination: 'Isha Yoga Centre',
        tripDate: '18 Nov 2026',
        passengerCount: 8,
        tripType: 'One Way',
        message: 'Airport pickup for wedding guests with luggage.',
        status: 'responded',
        createdAt: 1729945000,
      ),
    ];
  }
}
