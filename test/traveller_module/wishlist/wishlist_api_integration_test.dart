import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/presentation/widgets/logout_confirmation_dialog.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_catalog_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/domain/wishlist_service.dart';
import 'package:true_travels/traveller_module/features/wishlist/models/wishlist_models.dart';
import 'package:true_travels/traveller_module/features/wishlist/presentation/wishlist_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/providers/wishlist_provider.dart';
import 'package:true_travels/traveller_module/features/wishlist/services/wishlist_api_service.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/utils/screen_util.dart';

import '../../helpers/test_helpers.dart';

Map<String, String> _parseMultipartFields(http.Request request) {
  final contentType = request.headers['content-type'] ??
      request.headers['Content-Type'] ??
      '';
  final match = RegExp(r'boundary=([^;\s]+)').firstMatch(contentType);
  if (match == null) return const <String, String>{};
  final boundary = '--${match.group(1)!}';
  final bodyString = utf8.decode(request.bodyBytes, allowMalformed: true);
  final parts = bodyString.split(boundary);
  final fields = <String, String>{};
  for (final rawPart in parts) {
    final headerEnd = rawPart.indexOf('\r\n\r\n');
    if (headerEnd < 0) continue;
    final header = rawPart.substring(0, headerEnd);
    var value = rawPart.substring(headerEnd + 4);
    if (value.endsWith('\r\n')) {
      value = value.substring(0, value.length - 2);
    }
    final nameMatch = RegExp(r'name="([^"]+)"').firstMatch(header);
    if (nameMatch != null) {
      fields[nameMatch.group(1)!] = value;
    }
  }
  return fields;
}

Map<String, dynamic> _sample2528ViewPayload({
  bool includeBus3 = true,
  bool includeBus7 = false,
}) {
  final items = <Map<String, dynamic>>[
    if (includeBus3)
      {
        'wishlist_id': 91,
        'id': 503,
        'bus_id': 3,
        'led_id': 14,
        'bus_name': 'Kovai Express Liner',
        'bus_number': 'TN 57 CM 2031',
        'category': '1',
        'category_name': 'Tourist Bus',
        'seats': 45,
        'ac_type': '1',
        'ac_type_name': 'AC',
        'seating_layout_name': '2+2 Pushback',
        'fuel_type_name': 'Diesel (BS-VI)',
        'price_per_km': 53,
        'city': 'Coimbatore',
        'state': 'Tamil Nadu',
        'year': 2024,
        'rating': '4.8',
        'reviews_count': 24,
        'description': 'Luxury AC tourist coach.',
        'cover_photo': 'Assets/traveller_module/images/bus_example_1.png',
        'is_verified': true,
        'status': '1',
        'status_name': 'Active',
        'owner_name': 'Arun Travels',
        'owner_mobile': '9842100001',
        'liked': true,
        'liked_at': '2026-12-30 12:00:00',
      },
    if (includeBus7)
      {
        'wishlist_id': 92,
        'id': 507,
        'bus_id': 7,
        'led_id': 18,
        'bus_name': 'Nilgiri Tempo Executive',
        'bus_number': 'TN 38 NV 7700',
        'category': '2',
        'category_name': 'Tempo Traveller',
        'seats': 17,
        'ac_type': '1',
        'ac_type_name': 'AC',
        'seating_layout_name': '2+1 Recliner',
        'fuel_type_name': 'Diesel (BS-VI)',
        'price_per_km': 28,
        'city': 'Ooty',
        'state': 'Tamil Nadu',
        'year': 2025,
        'rating': '4.6',
        'reviews_count': 11,
        'description': 'Hill station executive traveller.',
        'cover_photo': 'Assets/traveller_module/images/bus_example_2.png',
        'is_verified': false,
        'status': '1',
        'status_name': 'Active',
        'owner_name': 'Nilgiri Fleet',
        'owner_mobile': '9842100009',
        'liked': true,
        'liked_at': '2026-12-30 12:10:00',
      },
  ];
  return {
    'error': false,
    'error_msg': 'Wishlist fetched',
    'count': items.length,
    'data': items,
  };
}

void main() {
  setUp(() {
    OwnerListingDropdownConfig.resetToDefaults();
    DeviceInfoService.setTestDeviceId('wishlist_test_device');
    WishlistService.items.value = {};
    FlutterSecureStorage.setMockInitialValues({
      'auth_cid': '77773333',
      'auth_f_token': 'cust_wish_token_101',
      'auth_user_id': '5',
      'auth_cus_type': '2',
      'auth_cus_type_name': 'Customer',
    });
  });

  tearDown(() {
    ApiWrapper.resetClient();
    DeviceInfoService.setTestDeviceId(null);
    OwnerListingDropdownConfig.resetToDefaults();
    WishlistService.items.value = {};
    FlutterSecureStorage.setMockInitialValues({});
  });

  test(
    'WishlistApiService & models: verifies 2526, 2527, 2528, and 2529 request parameters and response parsing',
    () async {
      final List<Map<String, String>> requests = <Map<String, String>>[];
      ApiWrapper.client = MockClient((request) async {
        expect(
          request.url.toString(),
          'https://true-bus.in/ai/api/m_api/',
        );
        expect(request.method, 'POST');
        final fields = _parseMultipartFields(request);
        requests.add(fields);
        final type = fields['type'];
        if (type == '2526') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Added to wishlist',
              'liked': true,
              'bus_id': 3,
              'count': 1,
            }),
            200,
          );
        }
        if (type == '2527') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Removed from wishlist',
              'liked': false,
              'bus_id': 3,
              'count': 0,
            }),
            200,
          );
        }
        if (type == '2528') {
          return http.Response(
            jsonEncode(_sample2528ViewPayload(includeBus3: true)),
            200,
          );
        }
        if (type == '2529') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Wishlist ids',
              'count': 2,
              'data': [3, '7', null, {'ignored': true}, 0],
            }),
            200,
          );
        }
        return http.Response('{"error": true}', 200);
      });

      final toggleResp = await WishlistApiService.toggleWishlist(busId: '3');
      expect(toggleResp.isSuccess, isTrue);
      expect(toggleResp.errorMsg, 'Added to wishlist');
      expect(toggleResp.liked, isTrue);
      expect(toggleResp.busId, '3');
      expect(toggleResp.count, 1);

      final viewResp = await WishlistApiService.fetchWishlistView();
      expect(viewResp.isSuccess, isTrue);
      expect(viewResp.count, 1);
      expect(viewResp.data, hasLength(1));
      final busItem = viewResp.data.first;
      expect(busItem.wishlistId, '91');
      expect(busItem.id, '503');
      expect(busItem.busId, '3');
      expect(busItem.ledId, '14');
      expect(busItem.busName, 'Kovai Express Liner');
      expect(busItem.busNumber, 'TN 57 CM 2031');
      expect(busItem.seats, 45);
      expect(busItem.seatingLayoutName, '2+2 Pushback');
      expect(busItem.fuelTypeName, 'Diesel (BS-VI)');
      expect(busItem.pricePerKm, '53');
      expect(busItem.reviewsCount, 24);
      expect(busItem.isVerified, isTrue);
      expect(busItem.ownerName, 'Arun Travels');
      expect(busItem.ownerMobile, '9842100001');
      expect(busItem.liked, isTrue);
      expect(busItem.likedAt, '2026-12-30 12:00:00');
      expect(busItem.toCustomerVehicleModel().vehicleId, '3');

      final idsResp = await WishlistApiService.fetchWishlistIds();
      expect(idsResp.isSuccess, isTrue);
      expect(idsResp.count, 2);
      expect(idsResp.data, ['3', '7']);
      expect(idsResp.busIdsAsInts, [3, 7]);
      expect(idsResp.busIdSet, {'3', '7'});

      final removeResp = await WishlistApiService.removeWishlistItem(busId: '3');
      expect(removeResp.isSuccess, isTrue);
      expect(removeResp.errorMsg, 'Removed from wishlist');
      expect(removeResp.liked, isFalse);
      expect(removeResp.busId, '3');
      expect(removeResp.count, 0);

      expect(requests, hasLength(4));
      expect(requests[0]['type'], '2526');
      expect(requests[0]['cid'], '77773333');
      expect(requests[0]['token'], 'cust_wish_token_101');
      expect(requests[0]['bus_id'], '3');
      expect(requests[0]['device_id'], 'wishlist_test_device');
      expect(requests[1]['type'], '2528');
      expect(requests[1]['token'], 'cust_wish_token_101');
      expect(requests[2]['type'], '2529');
      expect(requests[2]['token'], 'cust_wish_token_101');
      expect(requests[3]['type'], '2527');
      expect(requests[3]['bus_id'], '3');

      // Already-removed / invalid bus_id responses handled safely
      expect(
        () => WishlistApiService.removeWishlistItem(busId: '0'),
        throwsA(isA<WishlistApiException>()),
      );
      expect(
        () => WishlistApiService.toggleWishlist(busId: 'demo_bus_1'),
        throwsA(isA<WishlistApiException>()),
      );
    },
  );

  test(
    'WishlistIdsResponseModel parses integer array safely without treating data as objects',
    () {
      final model = WishlistIdsResponseModel.fromJson({
        'error': false,
        'error_msg': 'Wishlist ids',
        'count': 1,
        'data': [3],
      });
      expect(model.error, isFalse);
      expect(model.count, 1);
      expect(model.data, ['3']);
      expect(model.busIdsAsInts, [3]);
    },
  );

  testWidgets(
    'WishlistScreen handles loading, error + retry, populated API 2528 view, API 2527 removal using bus_id (not wishlist_id), and empty state',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final Completer<void> loadGate = Completer<void>();
      bool failNextView = true;
      bool removedBus3 = false;
      final List<Map<String, String>> captured2527 = <Map<String, String>>[];
      int calls2528 = 0;
      int calls2529 = 0;

      ApiWrapper.client = MockClient((request) async {
        final fields = _parseMultipartFields(request);
        final type = fields['type'];
        if (type == '2528') {
          calls2528++;
          if (!loadGate.isCompleted) {
            await loadGate.future;
          }
          if (failNextView) {
            return http.Response(
              jsonEncode({
                'error': true,
                'error_msg': 'Unable to fetch wishlist right now.',
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode(_sample2528ViewPayload(includeBus3: !removedBus3)),
            200,
          );
        }
        if (type == '2527') {
          captured2527.add(fields);
          removedBus3 = true;
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Removed from wishlist',
              'liked': false,
              'bus_id': 3,
              'count': 0,
            }),
            200,
          );
        }
        if (type == '2529') {
          calls2529++;
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Wishlist ids',
              'count': removedBus3 ? 0 : 1,
              'data': removedBus3 ? <int>[] : <int>[3],
            }),
            200,
          );
        }
        return http.Response('{"error": false, "data": []}', 200);
      });

      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return const WishlistScreen();
              },
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      // Loading indicator visible while 2528 is in flight
      expect(
        find.byKey(const ValueKey('wishlist_loading_indicator')),
        findsOneWidget,
      );

      // Complete initial failing load -> Error state + Retry button
      loadGate.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('wishlist_error_state')), findsOneWidget);
      expect(
        find.text('Unable to fetch wishlist right now.'),
        findsOneWidget,
      );

      // Retry succeeds -> populated 2528 vehicle card (bus_id 3, wishlist_id 91)
      failNextView = false;
      await tester.tap(find.byKey(const ValueKey('wishlist_retry_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('wishlist_card_3')), findsOneWidget);
      expect(find.text('Kovai Express Liner'), findsOneWidget);
      expect(find.text('My Wishlist (1)'), findsOneWidget);

      // Remove via 2527 -> sends bus_id '3' (NOT wishlist_id '91' or id '503') and refreshes 2529 + 2528
      final before2528 = calls2528;
      final before2529 = calls2529;
      await tester.tap(
        find.byKey(const ValueKey('wishlist_remove_button_3')),
      );
      await tester.pumpAndSettle();

      expect(captured2527, hasLength(1));
      expect(captured2527.first['bus_id'], '3');
      expect(calls2529, greaterThan(before2529));
      expect(calls2528, greaterThan(before2528));
      expect(find.byKey(const ValueKey('wishlist_empty_state')), findsOneWidget);
      expect(find.text('Your Wishlist is Empty'), findsOneWidget);
    },
  );

  testWidgets(
    'VehicleCatalogScreen, VehicleDetailsScreen, and HomeScreen synchronize heart icons via APIs 2529 & 2526 with duplicate-tap & error protection',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final Set<int> serverLikedIds = <int>{};
      int calls2526 = 0;
      bool failNext2526 = true;
      Completer<void>? toggleGate;

      ApiWrapper.client = MockClient((request) async {
        final fields = _parseMultipartFields(request);
        final type = fields['type'];
        if (type == '2508') {
          return http.Response(
            jsonEncode({'error': false, 'list_ids': {}, 'data': {}}),
            200,
          );
        }
        if (type == '2515') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Bus list',
              'count': 1,
              'data': [
                {
                  'id': 3,
                  'bus_name': 'Kovai Express Liner',
                  'bus_number': 'TN 57 CM 2031',
                  'category_name': 'Tourist Bus',
                  'seats': 45,
                  'ac_type_name': 'AC',
                  'price_per_km': 53,
                  'city': 'Coimbatore',
                  'status': '1',
                },
              ],
            }),
            200,
          );
        }
        if (type == '2514') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Details',
              'data': {
                'id': 3,
                'bus_name': 'Kovai Express Liner',
                'bus_number': 'TN 57 CM 2031',
                'category_name': 'Tourist Bus',
                'seats': 45,
                'ac_type_name': 'AC',
                'price_per_km': 53,
                'city': 'Coimbatore',
                'status': '1',
                'booked_dates': const [],
              },
            }),
            200,
          );
        }
        if (type == '2529') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Wishlist ids',
              'count': serverLikedIds.length,
              'data': serverLikedIds.toList(),
            }),
            200,
          );
        }
        if (type == '2526') {
          calls2526++;
          final gate = toggleGate;
          if (gate != null && !gate.isCompleted) {
            await gate.future;
          }
          if (failNext2526) {
            return http.Response(
              jsonEncode({
                'error': true,
                'error_msg': 'Server rejected toggle.',
              }),
              200,
            );
          }
          final bid = int.parse(fields['bus_id']!);
          final bool nowLiked;
          if (serverLikedIds.contains(bid)) {
            serverLikedIds.remove(bid);
            nowLiked = false;
          } else {
            serverLikedIds.add(bid);
            nowLiked = true;
          }
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg':
                  nowLiked ? 'Added to wishlist' : 'Removed from wishlist',
              'liked': nowLiked,
              'bus_id': bid,
              'count': serverLikedIds.length,
            }),
            200,
          );
        }
        return http.Response('{"error": false, "data": []}', 200);
      });

      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return const HomeScreen();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final homeHeart = find.byKey(const ValueKey('home_vehicle_heart_3'));
      expect(homeHeart, findsOneWidget);

      // Initially unliked -> outlined asset icon, not filled icon
      expect(find.byIcon(Icons.favorite_rounded), findsNothing);

      // 1. Failing 2526 call must NOT flip heart state
      await tester.tap(homeHeart);
      await tester.pumpAndSettle();
      expect(calls2526, 1);
      expect(find.byIcon(Icons.favorite_rounded), findsNothing);
      expect(find.text('Server rejected toggle.'), findsOneWidget);

      // 2. Successful 2526 with duplicate-tap protection while in flight
      failNext2526 = false;
      toggleGate = Completer<void>();
      await tester.tap(homeHeart);
      await tester.pump();
      await tester.tap(homeHeart); // duplicate tap while in flight -> ignored
      await tester.pump();
      expect(calls2526, 2);
      toggleGate.complete();
      await tester.pumpAndSettle();

      // Heart filled on HomeScreen
      final wishlistProvider = Provider.of<WishlistProvider>(
        tester.element(find.byType(HomeScreen)),
        listen: false,
      );
      expect(wishlistProvider.isVehicleWishlisted(vehicleId: '3'), isTrue);
      expect(wishlistProvider.count, 1);
      expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);

      // 3. Switch to Vehicle tab -> VehicleCatalogScreen shows synced filled heart
      await tester.tap(find.byKey(const ValueKey('nav_tab_2')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('catalog_vehicle_heart_3')),
          matching: find.byIcon(Icons.favorite_rounded),
        ),
        findsOneWidget,
      );

      // 4. Open VehicleDetailsScreen -> filled heart shown, tap toggles off via 2526
      ScaffoldMessenger.of(
        tester.element(find.byType(VehicleCatalogScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();
      final catalogScroll = find.descendant(
        of: find.byType(VehicleCatalogScreen),
        matching: find.byType(Scrollable),
      ).first;
      await tester.drag(catalogScroll, const Offset(0, -350));
      await tester.pumpAndSettle();
      final viewDetailsBtn = find.byKey(
        const ValueKey('catalog_view_details_3'),
      );
      await tester.ensureVisible(viewDetailsBtn);
      await tester.pumpAndSettle();
      await tester.tap(viewDetailsBtn);
      await tester.pumpAndSettle();
      final detailsHeart = find.byKey(const ValueKey('details_vehicle_heart_3'));
      expect(
        find.descendant(
          of: detailsHeart,
          matching: find.byIcon(Icons.favorite_rounded),
        ),
        findsOneWidget,
      );

      await tester.tap(detailsHeart);
      await tester.pumpAndSettle();
      expect(calls2526, 3);
      expect(wishlistProvider.isVehicleWishlisted(vehicleId: '3'), isFalse);
      expect(wishlistProvider.count, 0);
    },
  );

  test(
    'Session isolation: logout clears WishlistProvider, Owner sessions never load Customer wishlist, and account switch reloads new Customer IDs',
    () async {
      final Map<String, List<int>> idsByToken = {
        'cust_a_tok': [3, 9],
        'cust_b_tok': [12],
      };
      int ownerCalls = 0;

      ApiWrapper.client = MockClient((request) async {
        final fields = _parseMultipartFields(request);
        final type = fields['type'];
        final token = fields['token'] ?? '';
        if (token == 'owner_tok_99') {
          ownerCalls++;
        }
        if (type == '2529') {
          final ids = idsByToken[token] ?? const <int>[];
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Wishlist ids',
              'count': ids.length,
              'data': ids,
            }),
            200,
          );
        }
        if (type == '2526') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Added to wishlist',
              'liked': true,
              'bus_id': 3,
              'count': 1,
            }),
            200,
          );
        }
        return http.Response('{"error": false, "data": []}', 200);
      });

      final provider = WishlistProvider();
      addTearDown(provider.dispose);

      // Customer A session loads [3, 9]
      FlutterSecureStorage.setMockInitialValues({
        'auth_cid': '77773333',
        'auth_f_token': 'cust_a_tok',
        'auth_cus_type': '2',
        'auth_cus_type_name': 'Customer',
      });
      await provider.fetchWishlistIds();
      expect(provider.likedBusIds, {'3', '9'});
      expect(provider.isVehicleWishlisted(vehicleId: '3'), isTrue);

      // Switch to Owner session -> must clear Customer A wishlist & never call 2529/2526
      FlutterSecureStorage.setMockInitialValues({
        'auth_cid': '77773333',
        'auth_f_token': 'owner_tok_99',
        'auth_cus_type': '1',
        'auth_cus_type_name': 'Owner',
      });
      final ownerLoaded = await provider.fetchWishlistIds();
      expect(ownerLoaded, isFalse);
      expect(ownerCalls, 0);
      expect(provider.likedBusIds, isEmpty);
      expect(provider.isVehicleWishlisted(vehicleId: '3'), isFalse);

      final ownerToggle = await provider.toggleWishlistItem(
        const WishlistItem(
          vehicleId: '3',
          title: 'Bus 3',
          imageAsset: '',
          rating: '4.5',
          subtitle: '',
        ),
      );
      expect(ownerToggle.success, isFalse);
      expect(ownerCalls, 0);

      // Customer B logs in -> Customer A IDs never bleed over; loads [12]
      FlutterSecureStorage.setMockInitialValues({
        'auth_cid': '77773333',
        'auth_f_token': 'cust_b_tok',
        'auth_cus_type': '2',
        'auth_cus_type_name': 'Customer',
      });
      await provider.fetchWishlistIds();
      expect(provider.likedBusIds, {'12'});
      expect(provider.isVehicleWishlisted(vehicleId: '3'), isFalse);
      expect(provider.isVehicleWishlisted(vehicleId: '12'), isTrue);

      // Explicit clearSessionState (logout) wipes all cached state
      provider.clearSessionState();
      expect(provider.likedBusIds, isEmpty);
      expect(provider.remoteItems, isEmpty);
      expect(provider.count, 0);
    },
  );

  testWidgets(
    'LogoutConfirmationDialog API 2502 clears WishlistProvider session state on logout',
    (WidgetTester tester) async {
      FlutterSecureStorage.setMockInitialValues({
        'auth_cid': '77773333',
        'auth_f_token': 'cust_logout_tok',
        'auth_user_id': '5',
        'auth_cus_type': '2',
        'auth_cus_type_name': 'Customer',
      });
      ApiWrapper.client = MockClient((request) async {
        final fields = _parseMultipartFields(request);
        if (fields['type'] == '2529') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Wishlist ids',
              'count': 1,
              'data': [3],
            }),
            200,
          );
        }
        if (fields['type'] == '2502') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Logged out successfully',
              'user_id': '5',
              'cid': '77773333',
            }),
            200,
          );
        }
        return http.Response('{"error": false}', 200);
      });

      final wishlistProvider = WishlistProvider();
      await wishlistProvider.fetchWishlistIds();
      expect(wishlistProvider.likedBusIds, {'3'});

      final authProvider = AuthProvider();
      await authProvider.restoreSession();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<WishlistProvider>.value(
              value: wishlistProvider,
            ),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => showLogoutConfirmationDialog(context),
                    child: const Text('Open Logout'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Logout'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('confirm_logout_button')));
      await tester.pumpAndSettle();

      expect(wishlistProvider.likedBusIds, isEmpty);
      expect(wishlistProvider.remoteItems, isEmpty);
      expect(wishlistProvider.count, 0);
      wishlistProvider.dispose();
    },
  );
}

