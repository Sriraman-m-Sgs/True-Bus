import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_places_autocomplete_widgets/address_autocomplete_widgets.dart';
import 'package:google_maps_places_autocomplete_widgets/api/new_place_api_provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/config/maps_places_config.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/listing/services/service_area_places_service.dart';
import 'package:true_travels/owner_module/listing/presentation/list_vehicle_screen.dart';
import '../../helpers/test_helpers.dart';

void main() {
  test(
    'MapsPlacesConfig reads Android MethodChannel key safely and ServiceAreaPlacesApiProvider queries Places API (New) with fallback on failure',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      MapsPlacesConfig.clearCacheForTesting();

      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      expect(await MapsPlacesConfig.getAndroidPlacesApiKey(), isNull);

      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      MapsPlacesConfig.clearCacheForTesting();
      messenger.setMockMethodCallHandler(
        MapsPlacesConfig.channel,
        (call) async {
          if (call.method == MapsPlacesConfig.getPlacesApiKeyMethod) {
            return 'synthetic-android-key';
          }
          return null;
        },
      );
      expect(
        await MapsPlacesConfig.getAndroidPlacesApiKey(),
        'synthetic-android-key',
      );

      MapsPlacesConfig.clearCacheForTesting();
      messenger.setMockMethodCallHandler(
        MapsPlacesConfig.channel,
        (_) async => '   ',
      );
      expect(await MapsPlacesConfig.getAndroidPlacesApiKey(), isNull);

      messenger.setMockMethodCallHandler(MapsPlacesConfig.channel, null);
      debugDefaultTargetPlatformOverride = null;
      MapsPlacesConfig.clearCacheForTesting();

      Uri? capturedAutocompleteUri;
      Map<String, dynamic>? capturedAutocompleteBody;
      String? capturedApiKeyHeader;
      final mockClient = MockClient((request) async {
        if (request.url.path == '/v1/places:autocomplete') {
          capturedAutocompleteUri = request.url;
          capturedApiKeyHeader = request.headers['X-Goog-Api-Key'];
          capturedAutocompleteBody =
              json.decode(request.body) as Map<String, dynamic>;
          return http.Response(
            json.encode({
              'suggestions': [
                {
                  'placePrediction': {
                    'placeId': 'ChIJa_coimbatore',
                    'text': {'text': 'Coimbatore, Tamil Nadu, India'},
                    'structuredFormat': {
                      'mainText': {'text': 'Coimbatore'},
                      'secondaryText': {'text': 'Tamil Nadu, India'},
                    },
                  },
                },
              ],
            }),
            200,
          );
        }
        if (request.url.path == '/v1/places/ChIJa_coimbatore') {
          return http.Response(
            json.encode({
              'id': 'ChIJa_coimbatore',
              'displayName': {'text': 'Coimbatore'},
              'formattedAddress': 'Coimbatore, Tamil Nadu, India',
              'addressComponents': [
                {
                  'longText': 'Coimbatore',
                  'shortText': 'Coimbatore',
                  'types': ['locality', 'political'],
                },
              ],
            }),
            200,
          );
        }
        return http.Response('{"error":{"message":"Quota exceeded"}}', 429);
      });

      String? unavailableReason;
      final apiProvider = ServiceAreaPlacesApiProvider(
        sessionToken: 'session-123',
        mapsApiKey: 'synthetic-android-key',
        onUnavailable: (msg) => unavailableReason = msg,
        delegate: NewPlaceApiProvider(
          'session-123',
          'synthetic-android-key',
          'in',
          'en',
          client: mockClient,
        ),
      );

      final suggestions = await apiProvider.fetchSuggestions(
        'Coim',
        types: const [AutoCompleteType.cities],
      );
      expect(capturedAutocompleteUri?.host, 'places.googleapis.com');
      expect(capturedAutocompleteUri?.path, '/v1/places:autocomplete');
      expect(capturedApiKeyHeader, 'synthetic-android-key');
      expect(capturedAutocompleteBody?['includedRegionCodes'], ['in']);
      expect(capturedAutocompleteBody?['includedPrimaryTypes'], ['(cities)']);
      expect(suggestions.length, 1);
      expect(suggestions.first.description, 'Coimbatore, Tamil Nadu, India');

      final place = await apiProvider.getPlaceDetailFromId('ChIJa_coimbatore');
      expect(
        ServiceAreaPlacesApiProvider.extractCityName(
          place,
          fallbackSuggestion: suggestions.first,
        ),
        'Coimbatore',
      );
      expect(unavailableReason, isNull);

      final failingProvider = ServiceAreaPlacesApiProvider(
        sessionToken: 'session-fail',
        mapsApiKey: 'synthetic-android-key',
        onUnavailable: (msg) => unavailableReason = msg,
        delegate: NewPlaceApiProvider(
          'session-fail',
          'synthetic-android-key',
          'in',
          'en',
          client: MockClient((_) async => http.Response('Forbidden', 403)),
        ),
      );
      final empty = await failingProvider.fetchSuggestions(
        'Coim',
        types: const [AutoCompleteType.cities],
      );
      expect(empty, isEmpty);
      expect(
        unavailableReason,
        ServiceAreaPlacesApiProvider.defaultUnavailableMessage,
      );
    },
  );

  testWidgets(
    'ListVehicleScreen Step 1 collects required Base City and optional State while Step 2 removes multi-city Service Area UI',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: const MaterialApp(
              home: ListVehicleScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Ashok Leyland Sleeper',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 38 AB 1234',
      );
      provider.setVehicleCategory('Sleeper Coach');
      await tester.enterText(
        find.byKey(const ValueKey('seating_capacity_input')),
        '36',
      );
      provider.setAcType('AC');
      await tester.enterText(
        find.byKey(const ValueKey('price_per_km_input')),
        '32',
      );
      await tester.enterText(
        find.byKey(const ValueKey('base_city_input')),
        'Madurai',
      );
      await tester.enterText(
        find.byKey(const ValueKey('state_input')),
        'Tamil Nadu',
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step1_next_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step1_next_button')));
      await tester.pumpAndSettle();

      expect(provider.currentStep, 2);
      expect(provider.baseCity, 'Madurai');
      expect(provider.state, 'Tamil Nadu');
      expect(find.text('Service Area'), findsNothing);
      expect(
        find.byKey(const ValueKey('service_area_container')),
        findsNothing,
      );
    },
  );
}
