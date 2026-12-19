import 'package:flutter/material.dart';

/// Manages Owner vehicle availability slots, calendar navigation, and selected vehicle state.
class OwnerSlotProvider extends ChangeNotifier {
  static final DateTime minDate = DateTime(2025, 1);
  static final DateTime maxDate = DateTime(2040, 12);

  static const List<String> monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> shortMonthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  int _selectedTab = 0; // 0: Date Slots, 1: Time Slots
  int _selectedDay = 22;
  DateTime _currentMonth = DateTime(2026, 11);

  final Map<int, Color> _dayStatusColors = {
    17: const Color(0xFFA1C300),
    18: const Color(0xFFEF4444),
    19: const Color(0xFFA1C300),
    20: const Color(0xFFA1C300),
    21: const Color(0xFFC9F211),
  };

  int _selectedVehicleIndex = 0;
  final List<Map<String, dynamic>> _vehicles = [
    {
      'regNumber': 'TN 38 AB 4567',
      'specs': 'Force Tempo Traveller • AC Pushback',
      'shortSpecs': 'Tempo Traveller · 17 Seats',
      'type': 'Tempo Traveller',
      'seats': '17 SEAT',
      'isVerified': true,
      'statusBadge': 'Slots Configured (Nov 22-25)',
      'badgeBg': const Color(0xFFDCFCE7),
      'badgeText': const Color(0xFF15803D),
      'badgeDot': const Color(0xFF16A34A),
      'image': 'Assets/traveller_module/home_assets/tembo_image_1.png',
    },
    {
      'regNumber': 'TN 37 CD 7788',
      'specs': 'Ashok Leyland Mini Bus • 32 Seats • AC Pushback',
      'shortSpecs': 'Mini Bus · 32 Seats',
      'type': 'Mini Bus',
      'seats': '32 SEAT',
      'isVerified': false,
      'statusBadge': 'Partial Slots (2 days left)',
      'badgeBg': const Color(0xFFE0F2FE),
      'badgeText': const Color(0xFF0369A1),
      'badgeDot': const Color(0xFF0284C7),
      'image': 'Assets/traveller_module/home_assets/topexample_bus_image_1.png',
    },
    {
      'regNumber': 'TN 43 E 9921',
      'specs': 'Force Urbania Executive • 14 Seats • Luxury',
      'shortSpecs': 'Force Urbania · 14 Seats',
      'type': 'Tempo Traveller',
      'seats': '14 SEAT',
      'isVerified': false,
      'statusBadge': 'No Slots Added',
      'badgeBg': const Color(0xFFF1F5F9),
      'badgeText': const Color(0xFF64748B),
      'badgeDot': const Color(0xFF94A3B8),
      'image': 'Assets/traveller_module/home_assets/tembo_image_2.png',
    },
    {
      'regNumber': 'TN 09 BX 3314',
      'specs': 'BharatBenz Glider Coach • 45 Seats • Air Suspension',
      'shortSpecs': 'Glider Coach · 45 Seats',
      'type': 'Luxury Coach',
      'seats': '45 SEAT',
      'isVerified': false,
      'statusBadge': 'No Slots Added',
      'badgeBg': const Color(0xFFF1F5F9),
      'badgeText': const Color(0xFF64748B),
      'badgeDot': const Color(0xFF94A3B8),
      'image': 'Assets/traveller_module/home_assets/topexample_bus_image_2.png',
    },
  ];

  final Map<String, String> _vehicleStatus = {
    'TN 38 AB 4567': 'Slots Added',
    'TN 37 CD 7788': 'Partial Slots',
    'TN 43 E 9921': 'No Slots Added',
    'TN 09 BX 3314': 'No Slots Added',
  };
  final Map<String, String> _vehicleSlotDetails = {};

  DateTime _fromDate = DateTime(2026, 11, 22);
  DateTime _toDate = DateTime(2026, 11, 25);
  int _availabilityIndex = 0; // 0: Available, 1: Block, 2: Booked
  TimeOfDay _startTime = const TimeOfDay(hour: 6, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 22, minute: 0);
  String _selectedTripType = 'All Trip Types (Outstation & Local)';

  int get selectedTab => _selectedTab;
  int get selectedDay => _selectedDay;
  DateTime get currentMonth => _currentMonth;
  Map<int, Color> get dayStatusColors => _dayStatusColors;
  int get selectedVehicleIndex => _selectedVehicleIndex;
  List<Map<String, dynamic>> get vehicles => _vehicles;
  Map<String, String> get vehicleStatus => _vehicleStatus;
  Map<String, String> get vehicleSlotDetails => _vehicleSlotDetails;

  DateTime get fromDate => _fromDate;
  DateTime get toDate => _toDate;
  int get availabilityIndex => _availabilityIndex;
  TimeOfDay get startTime => _startTime;
  TimeOfDay get endTime => _endTime;
  String get selectedTripType => _selectedTripType;

  void setSelectedTab(int tab) {
    if (_selectedTab == tab) return;
    _selectedTab = tab;
    notifyListeners();
  }

  void setSelectedDay(int day) {
    if (_selectedDay == day) return;
    _selectedDay = day;
    notifyListeners();
  }

  void setSelectedVehicleIndex(int index) {
    if (index < 0 || index >= _vehicles.length) return;
    if (_selectedVehicleIndex == index) return;
    _selectedVehicleIndex = index;
    notifyListeners();
  }

  void setAvailabilityIndex(int index) {
    if (_availabilityIndex == index) return;
    _availabilityIndex = index;
    notifyListeners();
  }

  void setFromDate(DateTime date) {
    _fromDate = date;
    if (_toDate.isBefore(date)) {
      _toDate = date;
    }
    notifyListeners();
  }

  void setToDate(DateTime date) {
    _toDate = date;
    notifyListeners();
  }

  void setStartTime(TimeOfDay time) {
    _startTime = time;
    notifyListeners();
  }

  void setEndTime(TimeOfDay time) {
    _endTime = time;
    notifyListeners();
  }

  void setSelectedTripType(String tripType) {
    if (_selectedTripType == tripType) return;
    _selectedTripType = tripType;
    notifyListeners();
  }

  void previousMonth() {
    if (_currentMonth.isAfter(minDate)) {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
      final maxDays = DateTime(_currentMonth.year, _currentMonth.month + 1, 0).day;
      if (_selectedDay > maxDays) _selectedDay = maxDays;
      notifyListeners();
    }
  }

  void nextMonth() {
    if (_currentMonth.isBefore(maxDate)) {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
      final maxDays = DateTime(_currentMonth.year, _currentMonth.month + 1, 0).day;
      if (_selectedDay > maxDays) _selectedDay = maxDays;
      notifyListeners();
    }
  }

  void setMonthYear(int year, int month) {
    _currentMonth = DateTime(year, month);
    final maxDays = DateTime(year, month + 1, 0).day;
    if (_selectedDay > maxDays) _selectedDay = maxDays;
    notifyListeners();
  }

  static String formatDate(DateTime date) {
    return '${date.day} ${shortMonthNames[date.month - 1]} ${date.year}';
  }

  static String formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '${hour.toString().padLeft(2, '0')}:$minute $period';
  }

  String applyTimeSlotsToDateSlots() {
    Color statusColor;
    String statusLabel;
    if (_availabilityIndex == 0) {
      statusColor = const Color(0xFFA1C300);
      statusLabel = 'Slots Added';
    } else if (_availabilityIndex == 1) {
      statusColor = const Color(0xFFEF4444);
      statusLabel = 'Blocked';
    } else {
      statusColor = const Color(0xFFC9F211);
      statusLabel = 'Booked';
    }

    DateTime cur = _fromDate;
    while (!cur.isAfter(_toDate)) {
      if (cur.year == _currentMonth.year && cur.month == _currentMonth.month) {
        _dayStatusColors[cur.day] = statusColor;
      }
      cur = cur.add(const Duration(days: 1));
    }

    _selectedDay = _fromDate.day;
    _currentMonth = DateTime(_fromDate.year, _fromDate.month);

    final selectedReg = _vehicles[_selectedVehicleIndex]['regNumber']! as String;
    _vehicleStatus[selectedReg] = statusLabel;
    _vehicleSlotDetails[selectedReg] =
        '${formatDate(_fromDate)} - ${formatDate(_toDate)} (${formatTime(_startTime)} - ${formatTime(_endTime)})';
    _selectedTab = 0;

    notifyListeners();
    return 'Slots saved! Applied to Date Slots for ${formatDate(_fromDate)} to ${formatDate(_toDate)}';
  }
}

