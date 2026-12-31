import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/common/providers/profile_provider.dart';
import 'package:true_travels/features/common/providers/theme_provider.dart';
import 'package:true_travels/owner_module/home/providers/owner_dashboard_provider.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/slots/providers/owner_slot_provider.dart';
import 'package:true_travels/owner_module/subscription/providers/owner_subscription_provider.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
import 'package:true_travels/traveller_module/features/wishlist/providers/wishlist_provider.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';

const String mockTestToken = 'mock_session_token_001';
const int mockTestUserId = 9001;

/// Wraps [child] with the full application [MultiProvider] tree used by screens.
Widget wrapWithProviders(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
      ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
      ChangeNotifierProvider<ProfileProvider>(create: (_) => ProfileProvider()),
      ChangeNotifierProvider<WishlistProvider>(
        create: (_) => WishlistProvider(),
      ),
      ChangeNotifierProvider<TravellerHomeProvider>(
        create: (_) => TravellerHomeProvider(),
      ),
      ChangeNotifierProvider<EnquiryProvider>(create: (_) => EnquiryProvider()),
      ChangeNotifierProvider<BookingProvider>(create: (_) => BookingProvider()),
      ChangeNotifierProvider<OwnerDashboardProvider>(
        create: (_) => OwnerDashboardProvider(),
      ),
      ChangeNotifierProvider<OwnerSubscriptionProvider>(
        create: (_) => OwnerSubscriptionProvider(),
      ),
      ChangeNotifierProvider<OwnerSlotProvider>(
        create: (_) => OwnerSlotProvider(),
      ),
      ChangeNotifierProvider<OwnerVehicleListingProvider>(
        create: (_) => OwnerVehicleListingProvider(),
      ),
    ],
    child: child,
  );
}

/// Extracts form fields from either `application/x-www-form-urlencoded` or
/// `multipart/form-data` mocked [http.Request] instances, safely skipping binary file payloads.
Map<String, String> parseRequestFields(http.Request request) {
  final contentType = request.headers['content-type'] ??
      request.headers['Content-Type'] ??
      '';
  if (contentType.toLowerCase().startsWith('multipart/form-data')) {
    final boundaryMatch = RegExp(r'boundary=([^;\s]+)').firstMatch(contentType);
    if (boundaryMatch == null) return const {};
    final boundary = boundaryMatch.group(1)!;
    final raw = latin1.decode(request.bodyBytes);
    final parts = raw.split('--$boundary');
    final fields = <String, String>{};
    for (final part in parts) {
      if (part.trim().isEmpty || part.trim() == '--') continue;
      final splitIndex = part.indexOf('\r\n\r\n');
      if (splitIndex == -1) continue;
      final headerSection = part.substring(0, splitIndex);
      if (headerSection.contains('filename=')) {
        continue;
      }
      var value = part.substring(splitIndex + 4);
      if (value.endsWith('\r\n')) {
        value = value.substring(0, value.length - 2);
      }
      final nameMatch = RegExp(r'name="([^"]*)"').firstMatch(headerSection);
      if (nameMatch != null) {
        fields[nameMatch.group(1)!] = utf8.decode(latin1.encode(value));
      }
    }
    return fields;
  }
  return Map<String, String>.from(request.bodyFields);
}

