import 'package:flutter_test/flutter_test.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import '../../helpers/test_fixtures.dart';

void main() {
  test(
    'TravellerHomeProvider live search maps categories, matches actual fields, respects missing data, and preserves filters',
    () {
      final homeProvider = TravellerHomeProvider();
      homeProvider.setHomeVehicles(sampleHomeVehiclesForTests());
      addTearDown(homeProvider.dispose);

      const keywordExpectations = <String, String>{
        'Bus': TravellerHomeProvider.categoryBus,
        'Tourist Bus': TravellerHomeProvider.categoryBus,
        'Luxury Bus': TravellerHomeProvider.categoryBus,
        'Traveler': TravellerHomeProvider.categoryTempoTraveller,
        'Traveller': TravellerHomeProvider.categoryTempoTraveller,
        'Tempo Traveller': TravellerHomeProvider.categoryTempoTraveller,
        'Van': TravellerHomeProvider.categoryVan,
        'Coach Van': TravellerHomeProvider.categoryVan,
        'Urbania': TravellerHomeProvider.categoryUrbania,
        '  bUs  ': TravellerHomeProvider.categoryBus,
        '  tEmPo tRaVeLlEr ': TravellerHomeProvider.categoryTempoTraveller,
      };

      for (final entry in keywordExpectations.entries) {
        expect(
          TravellerHomeProvider.matchingCategoriesForSearch(entry.key),
          equals(<String>[entry.value]),
          reason: 'Keyword "${entry.key}" should map to ${entry.value}',
        );
      }

      expect(
        TravellerHomeProvider.matchingCategoriesForSearch('Helicopter'),
        isEmpty,
      );

      // Searching must preserve existing category selection & advanced filters
      homeProvider.selectCategoryAndOpenVehicles(
        TravellerHomeProvider.categoryBus,
      );
      homeProvider.applyFilters(
        vehicleType: 'Tourist Bus',
        capacity: 'Any',
        amenities: const {'Air Conditioned'},
        fuelType: 'Any',
      );

      homeProvider.setSearchQuery('  bus ');
      expect(homeProvider.searchQuery, '  bus ');
      expect(homeProvider.normalizedSearchQuery, 'bus');
      expect(
        homeProvider.selectedCatalogCategory,
        TravellerHomeProvider.categoryBus,
      );
      expect(homeProvider.selectedVehicleType, 'Tourist Bus');
      expect(homeProvider.selectedAmenities, contains('Air Conditioned'));
      expect(homeProvider.filteredHomeVehicles.length, 3);

      homeProvider.clearSearchQuery();
      expect(homeProvider.searchQuery, isEmpty);
      expect(homeProvider.selectedVehicleType, 'Tourist Bus');
      expect(homeProvider.selectedAmenities, contains('Air Conditioned'));
      expect(
        homeProvider.selectedCatalogCategory,
        TravellerHomeProvider.categoryBus,
      );

      // Verified approved dummy vehicle matches Diesel; unpopulated Petrol returns empty without fabrication
      homeProvider.applyFilters(
        vehicleType: 'All',
        capacity: 'Any',
        amenities: const {'All'},
        fuelType: 'Diesel',
      );
      expect(
        homeProvider.filteredHomeVehicles.map((e) => e['title']),
        equals(const ['Scania Metrolink Executive']),
      );
      homeProvider.applyFilters(
        vehicleType: 'All',
        capacity: 'Any',
        amenities: const {'All'},
        fuelType: 'Petrol',
      );
      expect(homeProvider.filteredHomeVehicles, isEmpty);
      homeProvider.resetFilters();
      expect(homeProvider.filteredHomeVehicles.length, 9);

      // Description matching works only when a description field exists
      expect(
        homeProvider.filterVehicles(
          const [
            {
              'title': 'Custom Coach',
              'description': 'Panoramic Himalayan Cruiser',
            },
          ],
          query: 'Himalayan',
        ),
        hasLength(1),
      );
      expect(
        homeProvider.filterVehicles(homeProvider.homeVehicles, query: 'Himalayan'),
        isEmpty,
      );

      // Typed CustomerVehicleModel lists and structured field search consistency
      expect(homeProvider.homeVehicleModels.length, homeProvider.homeVehicles.length);
      expect(
        homeProvider.catalogVehicleModels.length,
        homeProvider.catalogVehicles.length,
      );
      expect(
        homeProvider.filterVehicles(
          const [
            {
              'title': 'Coimbatore Express',
              'ownerVehicleType': 'Traveler',
              'regNumber': 'TN 38 CC 7788',
              'fuelType': 'Electric',
              'serviceAreas': ['Coimbatore', 'Pollachi'],
              'tripTypes': ['Local Trip', 'Outstation'],
            },
          ],
          query: 'Pollachi',
        ),
        hasLength(1),
      );
      expect(
        homeProvider.filterVehicles(
          const [
            {
              'title': 'Coimbatore Express',
              'serviceAreas': ['Coimbatore'],
              'tripTypes': ['Outstation'],
              'fuelType': 'Electric',
            },
          ],
          query: 'Electric',
        ),
        hasLength(1),
      );
    },
  );
}
