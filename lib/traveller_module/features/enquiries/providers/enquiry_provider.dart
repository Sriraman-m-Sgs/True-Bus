import 'package:flutter/foundation.dart';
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
  });
}

/// Manages Traveller booking/enquiry trips and category filter state.
class EnquiryProvider extends ChangeNotifier {
  String _selectedTab = 'All';

  final List<BookingTripItem> _trips = [
    const BookingTripItem(
      id: 'BK-101',
      title: 'Tourist Bus',
      status: 'Confirmed',
      category: 'Upcoming',
      route: 'Coimbatore → Ooty',
      date: '05 Dec 2026',
      seatCapacity: '32 Seats Available',
      rating: 4.5,
      imageAsset: 'Assets/traveller_module/my_enqury_Assets/booking_image_2.jpg',
    ),
    const BookingTripItem(
      id: 'BK-102',
      title: 'Tempo Van',
      status: 'Completed',
      category: 'Completed',
      route: 'Coimbatore → Ooty',
      date: '05 Dec 2026',
      seatCapacity: '32 Seats Available',
      rating: 4.5,
      imageAsset: 'Assets/traveller_module/my_enqury_Assets/booking_image_1.jpg',
    ),
    const BookingTripItem(
      id: 'BK-103',
      title: 'Luxury Tourist Bus',
      status: 'Confirmed',
      category: 'Upcoming',
      route: 'Chennai → Kodaikanal',
      date: '12 Dec 2026',
      seatCapacity: '49 Seats Available',
      rating: 4.8,
      imageAsset: 'Assets/traveller_module/my_enqury_Assets/booking_image_2.jpg',
    ),
    const BookingTripItem(
      id: 'BK-104',
      title: 'Tempo Traveller',
      status: 'Confirmed',
      category: 'Upcoming',
      route: 'Madurai → Rameswaram',
      date: '18 Dec 2026',
      seatCapacity: '12 Seats Available',
      rating: 4.7,
      imageAsset: 'Assets/traveller_module/my_enqury_Assets/booking_image_1.jpg',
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

