import 'package:flutter/foundation.dart';
import 'package:true_travels/traveller_module/features/vehicles/data/demo_vehicle_data.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';

/// Data model representing a Traveller booking / enquiry trip item.
class BookingTripItem {
  final String id;
  final String title;
  final String status; // 'Confirmed', 'Completed'
  final String category; // 'Upcoming', 'Completed'
  final String route;
  final String date;
  final String seatCapacity;
  final double rating;
  final String imageAsset;
  final String? vehicleId;
  final CustomerVehicleModel? vehicle;
  final String? tripPurpose;
  final String? seatsBooked;
  final String? vehicleFare;
  final String? taxesAndCharges;
  final String? totalPaid;
  final String? paymentStatus;
  final String? paymentMode;
  final String? transactionId;

  const BookingTripItem({
    required this.id,
    required this.title,
    required this.status,
    required this.category,
    required this.route,
    required this.date,
    required this.seatCapacity,
    required this.rating,
    required this.imageAsset,
    this.vehicleId,
    this.vehicle,
    this.tripPurpose,
    this.seatsBooked,
    this.vehicleFare,
    this.taxesAndCharges,
    this.totalPaid,
    this.paymentStatus,
    this.paymentMode,
    this.transactionId,
  });
}

/// Manages Traveller booking/enquiry trips and category filter state.
class EnquiryProvider extends ChangeNotifier {
  String _selectedTab = 'All';

  final List<BookingTripItem> _trips = [
    const BookingTripItem(
      id: 'TTB426873',
      title: 'Tourist Bus',
      status: 'Confirmed',
      category: 'Upcoming',
      route: 'Coimbatore → Ooty',
      date: '12 Jan 2027',
      seatCapacity: '32 Seats Available',
      seatsBooked: '28 Seats',
      rating: 4.5,
      imageAsset: 'Assets/traveller_module/my_enqury_Assets/booking_image_2.jpg',
      vehicleId: 'cat_bus_01',
      vehicleFare: '₹ 28,000',
      taxesAndCharges: '₹ 2,800',
      totalPaid: '₹ 30,800',
      paymentStatus: 'Paid',
      paymentMode: 'UPI',
      transactionId: 'UPI786543218',
    ),
    BookingTripItem(
      id: 'TTB427105',
      title: 'Scania Metrolink Executive',
      status: 'Confirmed',
      category: 'Upcoming',
      route: 'Chennai → Kodaikanal',
      date: '28 Jan 2027',
      seatCapacity: '45 Seats Available',
      seatsBooked: '40 Seats',
      rating: 4.8,
      imageAsset: 'Assets/traveller_module/images/bus_example_1.png',
      vehicleId: 'verified_bus_scania_01',
      vehicle: DemoVehicleData.verifiedApprovedDummyVehicleModel,
      tripPurpose: 'Corporate Outing',
      vehicleFare: '₹ 42,000',
      taxesAndCharges: '₹ 4,200',
      totalPaid: '₹ 46,200',
      paymentStatus: 'Paid',
      paymentMode: 'Card',
      transactionId: 'CRD912405632',
    ),
    const BookingTripItem(
      id: 'TTB425890',
      title: 'Tempo Van',
      status: 'Completed',
      category: 'Completed',
      route: 'Coimbatore → Munnar',
      date: '14 Oct 2026',
      seatCapacity: '12 Seats Available',
      seatsBooked: '10 Seats',
      rating: 4.6,
      imageAsset: 'Assets/traveller_module/my_enqury_Assets/booking_image_1.jpg',
      vehicleId: 'demo_van_01',
      tripPurpose: 'Family Trip',
      vehicleFare: '₹ 14,000',
      taxesAndCharges: '₹ 1,400',
      totalPaid: '₹ 15,400',
      paymentStatus: 'Paid',
      paymentMode: 'UPI',
      transactionId: 'UPI654209114',
    ),
    const BookingTripItem(
      id: 'TTB424618',
      title: 'Tempo Traveller',
      status: 'Completed',
      category: 'Completed',
      route: 'Madurai → Rameswaram',
      date: '28 Sep 2026',
      seatCapacity: '17 Seats Available',
      seatsBooked: '15 Seats',
      rating: 4.7,
      imageAsset: 'Assets/traveller_module/home_assets/traveler_example_image_1.png',
      vehicleId: 'home_tempo_01',
      tripPurpose: 'Temple Tour',
      vehicleFare: '₹ 18,500',
      taxesAndCharges: '₹ 1,850',
      totalPaid: '₹ 20,350',
      paymentStatus: 'Paid',
      paymentMode: 'Net Banking',
      transactionId: 'NBK503817420',
    ),
  ];

  String get selectedTab => _selectedTab;
  List<BookingTripItem> get trips => List.unmodifiable(_trips);
  int get countAll => _trips.length;
  int get countUpcoming =>
      _trips.where((t) => t.category == 'Upcoming').length;
  int get countCompleted =>
      _trips.where((t) => t.category == 'Completed').length;

  List<BookingTripItem> get filteredTrips {
    if (_selectedTab == 'All') return List.unmodifiable(_trips);
    return _trips.where((t) => t.category == _selectedTab).toList();
  }

  void setSelectedTab(String tab) {
    if (_selectedTab == tab) return;
    _selectedTab = tab;
    notifyListeners();
  }

  void addBookingTrip(BookingTripItem item) {
    _trips.insert(0, item);
    notifyListeners();
  }
}

