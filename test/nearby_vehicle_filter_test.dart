import 'package:flutter_test/flutter_test.dart';
import 'package:ridonova/features/home/data/models/ride_models.dart';
import 'package:ridonova/features/home/providers/ride_provider.dart';

void main() {
  group('parseRideTypeOrNull', () {
    test('parses bike, auto, and cab variants accurately', () {
      expect(parseRideTypeOrNull('Bike'), RideType.bike);
      expect(parseRideTypeOrNull('moto'), RideType.bike);
      expect(parseRideTypeOrNull('Auto'), RideType.auto);
      expect(parseRideTypeOrNull('Auto Rickshaw'), RideType.auto);
      expect(parseRideTypeOrNull('Cab'), RideType.cab);
      expect(parseRideTypeOrNull('Mini'), RideType.cab);
      expect(parseRideTypeOrNull('Sedan'), RideType.cab);
      expect(parseRideTypeOrNull('SUV'), RideType.cab);
      expect(parseRideTypeOrNull(''), isNull);
    });
  });

  group('NearbyDriverModel.matchesSelection', () {
    final bikeDriver = NearbyDriverModel(
      driverId: 'd1',
      latitude: 28.61,
      longitude: 77.20,
      heading: 0,
      distanceKm: 0.5,
      vehicleType: 'Bike',
      vehicleTypeId: 'vt_bike',
      rating: 4.9,
    );
    final autoDriver = NearbyDriverModel(
      driverId: 'd2',
      latitude: 28.62,
      longitude: 77.21,
      heading: 90,
      distanceKm: 0.8,
      vehicleType: 'Auto',
      vehicleTypeId: 'vt_auto',
      rating: 4.7,
    );
    final miniCabDriver = NearbyDriverModel(
      driverId: 'd3',
      latitude: 28.63,
      longitude: 77.22,
      heading: 180,
      distanceKm: 1.2,
      vehicleType: 'Mini',
      vehicleTypeId: 'vt_mini',
      rating: 4.8,
    );
    final suvCabDriver = NearbyDriverModel(
      driverId: 'd4',
      latitude: 28.64,
      longitude: 77.23,
      heading: 270,
      distanceKm: 1.5,
      vehicleType: 'SUV',
      vehicleTypeId: 'vt_suv',
      rating: 4.9,
    );

    final allDrivers = [bikeDriver, autoDriver, miniCabDriver, suvCabDriver];

    test('explore mode filters map markers strictly to selected RideType', () {
      final bikes = allDrivers
          .where((d) => d.matchesSelection(selectedRideType: RideType.bike))
          .map((d) => d.driverId)
          .toList();
      expect(bikes, ['d1']);

      final autos = allDrivers
          .where((d) => d.matchesSelection(selectedRideType: RideType.auto))
          .map((d) => d.driverId)
          .toList();
      expect(autos, ['d2']);

      final cabs = allDrivers
          .where((d) => d.matchesSelection(selectedRideType: RideType.cab))
          .map((d) => d.driverId)
          .toList();
      expect(cabs, ['d3', 'd4']);
    });

    test('vehicle selection mode filters to exact selectedVehicleTypeId when available', () {
      final miniOnly = allDrivers
          .where(
            (d) => d.matchesSelection(
              selectedRideType: RideType.cab,
              selectedVehicleTypeId: 'vt_mini',
            ),
          )
          .map((d) => d.driverId)
          .toList();
      expect(miniOnly, ['d3']);
    });

    test('fromJson parses nested vehicleType map and snake_case keys', () {
      final driver = NearbyDriverModel.fromJson({
        'id': 'drv_99',
        'lat': 28.61,
        'lng': 77.20,
        'vehicleType': {'id': 'vt_auto', 'name': 'Auto Rickshaw'},
      });

      expect(driver.driverId, 'drv_99');
      expect(driver.vehicleType, 'Auto Rickshaw');
      expect(driver.vehicleTypeId, 'vt_auto');
      expect(driver.matchesSelection(selectedRideType: RideType.auto), isTrue);
      expect(driver.matchesSelection(selectedRideType: RideType.bike), isFalse);
    });
  });
}
