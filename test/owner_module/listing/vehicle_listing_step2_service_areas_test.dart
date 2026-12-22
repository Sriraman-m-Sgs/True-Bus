import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_places_autocomplete_widgets/address_autocomplete_widgets.dart';
import 'package:google_maps_places_autocomplete_widgets/api/new_place_api_provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/features/common/config/maps_places_config.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/owner_module/listing/presentation/owner_listing_preview_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/listing/services/service_area_places_service.dart';
import 'package:true_travels/owner_module/listing/presentation/list_vehicle_screen.dart';
import '../../helpers/test_helpers.dart';
import '../../helpers/mock_services.dart';

void main() {
  test(
    'MapsPlacesConfig reads Android MethodChannel key safely and ServiceAreaPlacesApiProvider queries Places API (New) with fallback on failure',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      MapsPlacesConfig.clearCacheForTesting();

      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

      // Non-Android platform does not invoke Android channel
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      expect(await MapsPlacesConfig.getAndroidPlacesApiKey(), isNull);

      // Android platform reads key from `true_bus/maps_config` MethodChannel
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

      // Blank key returns null safely
      MapsPlacesConfig.clearCacheForTesting();
      messenger.setMockMethodCallHandler(
        MapsPlacesConfig.channel,
        (_) async => '   ',
      );
      expect(await MapsPlacesConfig.getAndroidPlacesApiKey(), isNull);

      messenger.setMockMethodCallHandler(MapsPlacesConfig.channel, null);
      debugDefaultTargetPlatformOverride = null;
      MapsPlacesConfig.clearCacheForTesting();

      // Verify Places API (New) request contract (`places.googleapis.com/v1`, India, (cities))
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

      // Failure degrades cleanly without throwing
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
    'ListVehicleScreen Step 2 Service Area uses Google Places city autocomplete, prevents duplicates, removes chips, and falls back to manual entry when key missing or API fails',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakePlaces = FakePlaceApiProvider();
      final provider = OwnerVehicleListingProvider()..setCurrentStep(2);
      provider.removeServiceDistrict('Coimbatore');
      provider.removeServiceDistrict('Ooty');
      addTearDown(provider.dispose);

      // 1. Autocomplete enabled when key is present
      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: ListVehicleScreen(
                placesApiKeyLoader: () async => 'synthetic-test-key',
                serviceAreaPlaceApiProvider: fakePlaces,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('service_area_toggle_button')),
      );
      await tester.tap(find.byKey(const ValueKey('service_area_toggle_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('service_area_autocomplete_input')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('service_area_manual_add_button')),
        findsNothing,
      );

      // Typing alone does not add a city
      await tester.tap(
        find.byKey(const ValueKey('service_area_autocomplete_input')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('service_area_autocomplete_input')),
        'Coim',
      );
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();

      expect(provider.serviceDistricts, isEmpty);
      expect(fakePlaces.requestedTypes, [AutoCompleteType.cities]);
      expect(find.text('Coimbatore, Tamil Nadu, India'), findsOneWidget);

      // Selecting suggestion adds chip & clears input
      await tester.tap(find.byKey(const ValueKey('service_area_suggestion_0')));
      await tester.pumpAndSettle();
      expect(provider.serviceDistricts, ['Coimbatore']);
      expect(
        tester
            .widget<TextField>(
              find.descendant(
                of: find.byKey(const ValueKey('service_area_autocomplete_input')),
                matching: find.byType(TextField),
              ),
            )
            .controller
            ?.text,
        isEmpty,
      );

      // Adding a second city succeeds
      fakePlaces.nextSuggestions = [
        Suggestion(
          'place_chennai',
          'Chennai, Tamil Nadu, India',
          mainText: 'Chennai',
        ),
      ];
      fakePlaces.nextPlaces['place_chennai'] = Place(
        name: 'Chennai',
        city: 'Chennai',
        formattedAddress: 'Chennai, Tamil Nadu, India',
      );
      await tester.tap(
        find.byKey(const ValueKey('service_area_autocomplete_input')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('service_area_autocomplete_input')),
        'Chen',
      );
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('service_area_suggestion_0')));
      await tester.pumpAndSettle();
      expect(provider.serviceDistricts, ['Coimbatore', 'Chennai']);

      // Case-insensitive duplicate prevention (suggestion or provider call)
      expect(provider.addServiceDistrict('coimbatore'), isFalse);
      expect(provider.addServiceDistrict('CHENNAI'), isFalse);
      expect(provider.serviceDistricts, ['Coimbatore', 'Chennai']);

      // Removing chip works
      await tester.tap(
        find.byKey(const ValueKey('remove_service_area_Coimbatore')),
      );
      await tester.pumpAndSettle();
      expect(provider.serviceDistricts, ['Chennai']);

      // Autocomplete runtime failure switches cleanly to non-blocking manual fallback
      fakePlaces.shouldThrow = true;
      await tester.tap(
        find.byKey(const ValueKey('service_area_autocomplete_input')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('service_area_autocomplete_input')),
        'Madurai',
      );
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('service_area_fallback_notice')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('service_area_manual_input')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('service_area_manual_add_button')),
      );
      await tester.pumpAndSettle();
      expect(provider.serviceDistricts, ['Chennai', 'Madurai']);

      // Remove all chips -> existing Service Area validation blocks Next
      await tester.tap(
        find.byKey(const ValueKey('remove_service_area_Chennai')),
      );
      await tester.tap(
        find.byKey(const ValueKey('remove_service_area_Madurai')),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('step2_service_area_error_text')),
        findsOneWidget,
      );

      // 2. Missing key starts in manual entry fallback directly
      final noKeyProvider = OwnerVehicleListingProvider()..setCurrentStep(2);
      noKeyProvider.removeServiceDistrict('Coimbatore');
      noKeyProvider.removeServiceDistrict('Ooty');
      addTearDown(noKeyProvider.dispose);

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: noKeyProvider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: ListVehicleScreen(
                key: const ValueKey('list_vehicle_no_key'),
                placesApiKeyLoader: () async => null,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('service_area_toggle_button')),
      );
      await tester.tap(find.byKey(const ValueKey('service_area_toggle_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('service_area_autocomplete_input')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('service_area_manual_input')),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const ValueKey('service_area_manual_input')),
        'Trichy',
      );
      await tester.tap(
        find.byKey(const ValueKey('service_area_manual_add_button')),
      );
      await tester.pumpAndSettle();
      expect(noKeyProvider.serviceDistricts, ['Trichy']);
    },
  );

  testWidgets(
    'Regression Task 4: Step 2 Service Area end-to-end Scenarios A-G (single/multiple select, duplicate normalization, individual removal, Step 1/2/3 & Preview consistency, long-name overflow, and empty state)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = OwnerVehicleListingProvider()
        ..setVehicleType('Luxury Bus')
        ..setSeatingCapacity('44 Seats')
        ..setMfgYear('2024')
        ..setLuggageSpace('Yes')
        ..setFuelType('Diesel')
        ..setSeatingConfiguration('Seater')
        ..setSeatingLayout('2+2');
      provider.removeServiceDistrict('Coimbatore');
      provider.removeServiceDistrict('Ooty');
      addTearDown(provider.dispose);

      final fakePlaces = FakePlaceApiProvider();

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: ListVehicleScreen(
                placesApiKeyLoader: () async => 'synthetic-test-key',
                serviceAreaPlaceApiProvider: fakePlaces,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Complete Step 1 so Step 1 <-> Step 2 round-trips succeed
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Volvo 9600',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 38 AB 4567',
      );
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Scenario G (Empty state) -> 'Select service areas' & empty Preview check
      expect(find.text('Select service areas'), findsOneWidget);
      final emptyPreview = OwnerListingPreviewData.fromListingState(
        provider,
        vehicleName: 'Volvo 9600',
        regNumber: 'TN 38 AB 4567',
      );
      expect(emptyPreview.serviceAreas, isEmpty);

      // Empty search input does not modify serviceAreas
      await tester.ensureVisible(
        find.byKey(const ValueKey('service_area_toggle_button')),
      );
      await tester.tap(find.byKey(const ValueKey('service_area_toggle_button')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('service_area_autocomplete_input')),
        '   ',
      );
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      expect(provider.serviceDistricts, isEmpty);
      expect(provider.addServiceDistrict('   '), isFalse);

      // Scenario A – Single selection via Google Places autocomplete
      await tester.enterText(
        find.byKey(const ValueKey('service_area_autocomplete_input')),
        'Coim',
      );
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('service_area_suggestion_0')));
      await tester.pumpAndSettle();

      expect(provider.serviceDistricts, ['Coimbatore']);
      expect(find.text('Coimbatore'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('remove_service_area_Coimbatore')),
        findsOneWidget,
      );

      // Scenario B – Multiple selections retain order
      Future<void> selectPlace(
        String id,
        String query,
        String city,
        String desc,
      ) async {
        fakePlaces.nextSuggestions = [
          Suggestion(id, desc, mainText: city),
        ];
        fakePlaces.nextPlaces[id] = Place(
          name: city,
          city: city,
          formattedAddress: desc,
        );
        await tester.tap(
          find.byKey(const ValueKey('service_area_autocomplete_input')),
        );
        await tester.enterText(
          find.byKey(const ValueKey('service_area_autocomplete_input')),
          query,
        );
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('service_area_suggestion_0')));
        await tester.pumpAndSettle();
      }

      await selectPlace(
        'place_chennai',
        'Chen',
        'Chennai',
        'Chennai, Tamil Nadu, India',
      );
      await selectPlace(
        'place_madurai',
        'Madu',
        'Madurai',
        'Madurai, Tamil Nadu, India',
      );
      expect(provider.serviceDistricts, ['Coimbatore', 'Chennai', 'Madurai']);

      // Scenario C – Duplicate prevention (UI suggestion + case/whitespace variants)
      await selectPlace(
        'place_coimbatore_dup',
        'Coim',
        '  coimbatore  ',
        'Coimbatore, Tamil Nadu, India',
      );
      expect(provider.serviceDistricts, ['Coimbatore', 'Chennai', 'Madurai']);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Scenario G – Capitalization, internal whitespace normalization & long location name (no overflow)
      expect(provider.addServiceDistrict('  New   Delhi  '), isTrue);
      expect(provider.serviceDistricts, [
        'Coimbatore',
        'Chennai',
        'Madurai',
        'New Delhi',
      ]);
      expect(provider.addServiceDistrict('new    delhi'), isFalse);

      const longCityName =
          'Thiruvananthapuram Metropolitan Corridor Zone South';
      expect(provider.addServiceDistrict(longCityName), isTrue);
      await tester.pumpAndSettle();
      expect(find.text(longCityName), findsOneWidget);

      // Scenario D – Individual removal keeps others intact and allows re-selecting removed city
      await tester.ensureVisible(
        find.byKey(const ValueKey('remove_service_area_Chennai')),
      );
      await tester.tap(
        find.byKey(const ValueKey('remove_service_area_Chennai')),
      );
      await tester.pumpAndSettle();
      expect(provider.serviceDistricts, [
        'Coimbatore',
        'Madurai',
        'New Delhi',
        longCityName,
      ]);

      await selectPlace(
        'place_chennai',
        'Chen',
        'Chennai',
        'Chennai, Tamil Nadu, India',
      );
      expect(provider.serviceDistricts, [
        'Coimbatore',
        'Madurai',
        'New Delhi',
        longCityName,
        'Chennai',
      ]);

      // Scenario E – Persistence across Step 2 -> Step 3 -> Step 2 -> Step 1 -> Step 2
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step3_back_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('listing_step3_back_button')),
      );
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step2_back_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('listing_step2_back_button')),
      );
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);
      expect(provider.serviceDistricts, [
        'Coimbatore',
        'Madurai',
        'New Delhi',
        longCityName,
        'Chennai',
      ]);

      // Scenario F – Preview reflects exact selection, deduplicates, handles long names, and reflects removal
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_preview_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_preview_button')));
      await tester.pumpAndSettle();
      expect(find.byType(OwnerListingPreviewScreen), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Service Areas'),
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('owner_preview_scroll_view')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      for (final city in ['Madurai', 'New Delhi', longCityName, 'Chennai']) {
        expect(find.text(city), findsOneWidget);
      }
      expect(find.textContaining('Coimbatore'), findsWidgets);

      // Return to Step 2, remove Madurai, reopen Preview -> Madurai removed cleanly
      await tester.tap(find.byKey(const ValueKey('owner_preview_back_button')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step3_back_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('listing_step3_back_button')),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('remove_service_area_Madurai')),
      );
      await tester.tap(
        find.byKey(const ValueKey('remove_service_area_Madurai')),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_preview_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_preview_button')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Service Areas'),
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('owner_preview_scroll_view')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Madurai'), findsNothing);
      expect(find.text('New Delhi'), findsOneWidget);
      expect(find.text(longCityName), findsOneWidget);
      expect(find.text('Chennai'), findsOneWidget);
    },
  );

  testWidgets(
    'Service Area autocomplete preserves FocusNode, controller, and open keyboard without flickering across single/multi suggestion selection, typing, clear, toggle, and navigation exit',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = OwnerVehicleListingProvider()..setCurrentStep(2);
      provider.removeServiceDistrict('Coimbatore');
      provider.removeServiceDistrict('Ooty');
      addTearDown(provider.dispose);

      final fakePlaces = FakePlaceApiProvider();

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: Builder(
                  builder: (context) => Center(
                    child: ElevatedButton(
                      key: const ValueKey('push_listing_btn'),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ListVehicleScreen(
                              placesApiKeyLoader: () async =>
                                  'synthetic-test-key',
                              serviceAreaPlaceApiProvider: fakePlaces,
                            ),
                          ),
                        );
                      },
                      child: const Text('Open Listing'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('push_listing_btn')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('service_area_toggle_button')),
      );
      await tester.tap(find.byKey(const ValueKey('service_area_toggle_button')));
      await tester.pumpAndSettle();

      final inputFinder = find.descendant(
        of: find.byKey(const ValueKey('service_area_autocomplete_input')),
        matching: find.byType(TextField),
      );
      expect(inputFinder, findsOneWidget);

      // 1. Focus opens keyboard cleanly
      await tester.tap(inputFinder);
      await tester.pumpAndSettle();

      final TextField initialField = tester.widget<TextField>(inputFinder);
      final FocusNode focusNode = initialField.focusNode!;
      final TextEditingController controller = initialField.controller!;
      expect(focusNode.hasFocus, isTrue);
      expect(tester.testTextInput.hasAnyClients, isTrue);

      final List<bool> focusHistory = <bool>[];
      void trackFocus() => focusHistory.add(focusNode.hasFocus);
      focusNode.addListener(trackFocus);

      // 2. Typing opens suggestion dropdown without dropping focus
      tester.testTextInput.enterText('Coim');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('service_area_suggestion_0')), findsOneWidget);
      expect(focusNode.hasFocus, isTrue);

      // 3. Selecting first suggestion processes value & NEVER hides/flickers keyboard
      await tester.tap(find.byKey(const ValueKey('service_area_suggestion_0')));
      await tester.pumpAndSettle();

      expect(provider.serviceDistricts, ['Coimbatore']);
      expect(controller.text, isEmpty);
      expect(focusNode.hasFocus, isTrue);
      expect(tester.testTextInput.hasAnyClients, isTrue);
      expect(
        focusHistory,
        isNot(contains(false)),
        reason: 'Keyboard focus must never drop during suggestion selection',
      );

      final TextField rebuiltField = tester.widget<TextField>(inputFinder);
      expect(rebuiltField.focusNode, same(focusNode));
      expect(rebuiltField.controller, same(controller));
      expect(find.byKey(const ValueKey('service_area_suggestion_0')), findsNothing);

      // 4 & 5. Continue typing directly without re-tapping field and select 2nd suggestion
      fakePlaces.nextSuggestions = [
        Suggestion(
          'place_chennai',
          'Chennai, Tamil Nadu, India',
          mainText: 'Chennai',
        ),
      ];
      fakePlaces.nextPlaces['place_chennai'] = Place(
        name: 'Chennai',
        city: 'Chennai',
        formattedAddress: 'Chennai, Tamil Nadu, India',
      );
      tester.testTextInput.enterText('Chen');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Chennai, Tamil Nadu, India'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('service_area_suggestion_0')));
      await tester.pumpAndSettle();
      expect(provider.serviceDistricts, ['Coimbatore', 'Chennai']);
      expect(controller.text, isEmpty);
      expect(focusNode.hasFocus, isTrue);
      expect(tester.testTextInput.hasAnyClients, isTrue);
      expect(focusHistory, isNot(contains(false)));

      // Clear button clears text & suggestions while still keeping focus
      tester.testTextInput.enterText('Madu');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('service_area_suggestion_0')), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('service_area_clear_input_button')),
      );
      await tester.pumpAndSettle();
      expect(controller.text, isEmpty);
      expect(find.byKey(const ValueKey('service_area_suggestion_0')), findsNothing);
      expect(focusNode.hasFocus, isTrue);
      expect(focusHistory, isNot(contains(false)));

      // 6. Toggle dismisses dropdown & reopens smoothly
      await tester.tap(find.byKey(const ValueKey('service_area_toggle_button')));
      await tester.pumpAndSettle();
      expect(focusNode.hasFocus, isFalse);
      expect(find.byKey(const ValueKey('service_area_autocomplete_input')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('service_area_toggle_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('service_area_autocomplete_input')), findsOneWidget);
      await tester.tap(inputFinder);
      await tester.pumpAndSettle();
      expect(focusNode.hasFocus, isTrue);

      tester.testTextInput.enterText('Trichy');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('service_area_suggestion_0')), findsOneWidget);

      // 7. Navigating away while suggestions overlay is open disposes cleanly without lifecycle errors
      focusNode.removeListener(trackFocus);
      await tester.tap(find.byKey(const ValueKey('stepper_step_1')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);
      expect(find.byKey(const ValueKey('service_area_suggestion_0')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('listing_appbar_back_button')));
      await tester.pumpAndSettle();
      expect(find.byType(ListVehicleScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
