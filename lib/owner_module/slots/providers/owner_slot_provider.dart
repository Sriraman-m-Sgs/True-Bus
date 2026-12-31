import 'package:flutter/material.dart';
import 'package:true_travels/owner_module/listing/models/bus_list_models.dart';

/// Outcome returned after validating or applying local slot changes.
class SlotApplyOutcome {
  final bool success;
  final String message;
  final Set<String> invalidFields;

  const SlotApplyOutcome({
    required this.success,
    required this.message,
    this.invalidFields = const <String>{},
  });
}

/// Manages Owner vehicle availability slots, calendar navigation, and selected
/// API `2516` backend vehicle state.
///
/// Note: Dedicated backend Slot Retrieval and Slot Save/Update APIs do not
/// exist yet, so configured slot dates/times/notes remain local to the session.
class OwnerSlotProvider extends ChangeNotifier {
  static final DateTime calendarMinDate = DateTime(2025, 1);
  static final DateTime maxDate = DateTime(2040, 12, 31);

  static DateTime Function() _clock = DateTime.now;

  @visibleForTesting
  static void setTestClock(DateTime Function()? clockOverride) {
    _clock = clockOverride ?? DateTime.now;
  }

  static DateTime get now => _clock();

  static DateTime get todayDateOnly {
    final current = _clock();
    return DateTime(current.year, current.month, current.day);
  }

  /// Dynamic minimum date (`today`) for creating or editing operational slots.
  static DateTime get minDate => todayDateOnly;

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

  OwnerSlotProvider() {
    final today = todayDateOnly;
    _selectedDay = today.day;
    _currentMonth = DateTime(today.year, today.month);
    _fromDate = today;
    _toDate = today.add(const Duration(days: 3));
  }

  int _selectedTab = 0; // 0: Date Slots, 1: Time Slots
  late int _selectedDay;
  late DateTime _currentMonth;

  /// Keyed by `'${vehicleId}|${year}-${month}'` so local slot markers remain
  /// isolated per backend vehicle ID.
  final Map<String, Map<int, Color>> _dayStatusColorsByVehicleMonth = {};

  List<BusSummaryItem> _vehicles = const <BusSummaryItem>[];
  String? _selectedVehicleId;

  /// Keyed by backend `bus.id` (never registration number or list index).
  final Map<String, String> _vehicleStatus = {};
  final Map<String, String> _vehicleSlotDetails = {};

  late DateTime _fromDate;
  late DateTime _toDate;
  int _availabilityIndex = 0; // 0: Available, 1: Block, 2: Booked
  TimeOfDay _startTime = const TimeOfDay(hour: 6, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 22, minute: 0);
  String _selectedTripType = 'All Trip Types (Outstation & Local)';

  int get selectedTab => _selectedTab;
  int get selectedDay => _selectedDay;
  DateTime get currentMonth => _currentMonth;

  Map<int, Color> get dayStatusColors {
    final vehicleId = (_selectedVehicleId ?? '').trim();
    if (vehicleId.isEmpty) return const <int, Color>{};
    final key = '$vehicleId|${_currentMonth.year}-${_currentMonth.month}';
    return Map<int, Color>.unmodifiable(
      _dayStatusColorsByVehicleMonth[key] ?? const <int, Color>{},
    );
  }

  List<BusSummaryItem> get vehicles => List<BusSummaryItem>.unmodifiable(_vehicles);
  String? get selectedVehicleId => _selectedVehicleId;

  BusSummaryItem? get selectedVehicle {
    if (_vehicles.isEmpty) return null;
    final targetId = (_selectedVehicleId ?? '').trim();
    if (targetId.isNotEmpty) {
      for (final bus in _vehicles) {
        if (bus.id == targetId) return bus;
      }
    }
    return _vehicles.first;
  }

  int get selectedVehicleIndex {
    if (_vehicles.isEmpty) return -1;
    final targetId = (_selectedVehicleId ?? '').trim();
    final idx = _vehicles.indexWhere((bus) => bus.id == targetId);
    return idx >= 0 ? idx : 0;
  }

  Map<String, String> get vehicleStatus => Map.unmodifiable(_vehicleStatus);
  Map<String, String> get vehicleSlotDetails =>
      Map.unmodifiable(_vehicleSlotDetails);

  DateTime get fromDate => _fromDate;
  DateTime get toDate => _toDate;
  int get availabilityIndex => _availabilityIndex;
  TimeOfDay get startTime => _startTime;
  TimeOfDay get endTime => _endTime;
  String get selectedTripType => _selectedTripType;

  /// Syncs the provider with real Owner buses from API `2516`.
  /// Automatically selects [preferredVehicleId] when supplied and present.
  void syncVehicles(
    List<BusSummaryItem> buses, {
    String? preferredVehicleId,
  }) {
    final preferred = (preferredVehicleId ?? '').trim();
    String? nextSelectedId = _selectedVehicleId;

    if (preferred.isNotEmpty && buses.any((b) => b.id == preferred)) {
      nextSelectedId = preferred;
    } else if (nextSelectedId == null ||
        !buses.any((b) => b.id == nextSelectedId)) {
      nextSelectedId = buses.isNotEmpty ? buses.first.id : null;
    }

    final bool listChanged = !_sameVehicleList(_vehicles, buses);
    final bool selectionChanged = nextSelectedId != _selectedVehicleId;
    if (!listChanged && !selectionChanged) return;

    _vehicles = List<BusSummaryItem>.unmodifiable(buses);
    _selectedVehicleId = nextSelectedId;
    notifyListeners();
  }

  static bool _sameVehicleList(
    List<BusSummaryItem> a,
    List<BusSummaryItem> b,
  ) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id ||
          a[i].busNumber != b[i].busNumber ||
          a[i].busName != b[i].busName ||
          a[i].status != b[i].status ||
          a[i].coverPhotoUrl != b[i].coverPhotoUrl) {
        return false;
      }
    }
    return true;
  }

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

  void setSelectedVehicleId(String vehicleId) {
    final trimmed = vehicleId.trim();
    if (trimmed.isEmpty || !_vehicles.any((b) => b.id == trimmed)) return;
    if (_selectedVehicleId == trimmed) return;
    _selectedVehicleId = trimmed;
    notifyListeners();
  }

  void setSelectedVehicleIndex(int index) {
    if (index < 0 || index >= _vehicles.length) return;
    setSelectedVehicleId(_vehicles[index].id);
  }

  void setAvailabilityIndex(int index) {
    if (_availabilityIndex == index) return;
    _availabilityIndex = index;
    notifyListeners();
  }

  void setFromDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    _fromDate = normalized;
    if (_toDate.isBefore(normalized)) {
      _toDate = normalized;
    }
    notifyListeners();
  }

  void setToDate(DateTime date) {
    _toDate = DateTime(date.year, date.month, date.day);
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
    if (_currentMonth.isAfter(calendarMinDate)) {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
      final maxDays =
          DateTime(_currentMonth.year, _currentMonth.month + 1, 0).day;
      if (_selectedDay > maxDays) _selectedDay = maxDays;
      notifyListeners();
    }
  }

  void nextMonth() {
    if (_currentMonth.isBefore(DateTime(maxDate.year, maxDate.month))) {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
      final maxDays =
          DateTime(_currentMonth.year, _currentMonth.month + 1, 0).day;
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

  static bool isPastDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    return normalized.isBefore(todayDateOnly);
  }

  static bool isToday(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    return normalized == todayDateOnly;
  }

  static bool isPastTimeForDate(DateTime date, TimeOfDay time) {
    if (!isToday(date)) return false;
    final current = _clock();
    final nowMinutes = current.hour * 60 + current.minute;
    final candidateMinutes = time.hour * 60 + time.minute;
    return candidateMinutes < nowMinutes;
  }

  static DateTime clampSelectableDate(DateTime candidate, DateTime minAllowed) {
    final normalizedCandidate = DateTime(
      candidate.year,
      candidate.month,
      candidate.day,
    );
    final normalizedMin = DateTime(
      minAllowed.year,
      minAllowed.month,
      minAllowed.day,
    );
    if (normalizedCandidate.isBefore(normalizedMin)) return normalizedMin;
    if (normalizedCandidate.isAfter(maxDate)) return maxDate;
    return normalizedCandidate;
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

  /// Validates date/time slot rules independently of UI pickers.
  SlotApplyOutcome validateTimeSlots({bool requireSelectedVehicle = true}) {
    final Set<String> invalid = <String>{};
    String? error;

    final normalizedFrom = DateTime(_fromDate.year, _fromDate.month, _fromDate.day);
    final normalizedTo = DateTime(_toDate.year, _toDate.month, _toDate.day);

    if (isPastDate(normalizedFrom)) {
      invalid.add('from_date');
      error ??= 'From Date cannot be in the past.';
    }
    if (normalizedTo.isBefore(normalizedFrom)) {
      invalid.add('to_date');
      error ??= 'To Date must be on or after From Date.';
    }
    if (!invalid.contains('from_date') &&
        isPastTimeForDate(normalizedFrom, _startTime)) {
      invalid.add('start_time');
      error ??= 'Start Time cannot be in the past for today.';
    }
    final startMinutes = _startTime.hour * 60 + _startTime.minute;
    final endMinutes = _endTime.hour * 60 + _endTime.minute;
    if (endMinutes <= startMinutes) {
      invalid.add('end_time');
      error ??= 'End Time must be later than Start Time.';
    }
    if (invalid.isEmpty && requireSelectedVehicle && selectedVehicle == null) {
      invalid.add('vehicle');
      error = 'Please select an Owner vehicle first.';
    }

    if (invalid.isNotEmpty) {
      return SlotApplyOutcome(
        success: false,
        message: error!,
        invalidFields: Set<String>.unmodifiable(invalid),
      );
    }
    return const SlotApplyOutcome(success: true, message: '');
  }

  String applyTimeSlotsToDateSlots() {
    final validation = validateTimeSlots(requireSelectedVehicle: true);
    if (!validation.success) {
      return validation.message;
    }

    final vehicle = selectedVehicle!;
    final Color statusColor;
    final String statusLabel;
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

    DateTime cur = DateTime(_fromDate.year, _fromDate.month, _fromDate.day);
    final end = DateTime(_toDate.year, _toDate.month, _toDate.day);
    while (!cur.isAfter(end)) {
      final monthKey = '${vehicle.id}|${cur.year}-${cur.month}';
      final dayMap = _dayStatusColorsByVehicleMonth.putIfAbsent(
        monthKey,
        () => <int, Color>{},
      );
      dayMap[cur.day] = statusColor;
      cur = cur.add(const Duration(days: 1));
    }

    _selectedDay = _fromDate.day;
    _currentMonth = DateTime(_fromDate.year, _fromDate.month);

    _vehicleStatus[vehicle.id] = statusLabel;
    _vehicleSlotDetails[vehicle.id] =
        '${formatDate(_fromDate)} - ${formatDate(_toDate)} (${formatTime(_startTime)} - ${formatTime(_endTime)})';
    _selectedTab = 0;

    notifyListeners();
    return 'Slots saved locally for preview (${formatDate(_fromDate)} to ${formatDate(_toDate)}).';
  }

  /// Clears session-scoped vehicle list and local slot edits on logout/expiry.
  void clearSessionState() {
    final today = todayDateOnly;
    _vehicles = const <BusSummaryItem>[];
    _selectedVehicleId = null;
    _vehicleStatus.clear();
    _vehicleSlotDetails.clear();
    _dayStatusColorsByVehicleMonth.clear();
    _selectedDay = today.day;
    _currentMonth = DateTime(today.year, today.month);
    _fromDate = today;
    _toDate = today.add(const Duration(days: 3));
    _availabilityIndex = 0;
    _startTime = const TimeOfDay(hour: 6, minute: 0);
    _endTime = const TimeOfDay(hour: 22, minute: 0);
    _selectedTripType = 'All Trip Types';
    _selectedTab = 0;
    notifyListeners();
  }
}

