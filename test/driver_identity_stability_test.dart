import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ridonova/features/home/data/models/ride_models.dart';
import 'package:ridonova/features/home/data/repositories/ride_repository.dart';
import 'package:ridonova/features/home/providers/ride_provider.dart';
import 'package:ridonova/core/services/socket_service.dart';
import 'package:ridonova/core/network/api_response.dart';

class FakeRideRepository implements RideRepository {
  RideModel? activeRide;

  @override
  Future<ApiResponse<RideModel?>> getActiveRide() async {
    return ApiResponse.success(activeRide);
  }

  @override
  Future<ApiResponse<CaptainModel>> getDriverProfile(String rideId) async {
    return ApiResponse.success(
      CaptainModel(
        id: 'usr-driver-1',
        name: 'Usama',
        phone: '9899152923',
        rating: 4.9,
        vehicleNumber: 'DL 01 AB 1234',
        vehicleModel: 'Swift Dzire',
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeSocketService extends SocketService {
  final _locationController = StreamController<Map<String, dynamic>>.broadcast();
  final _statusController = StreamController<Map<String, dynamic>>.broadcast();

  @override
  Stream<Map<String, dynamic>> get locationUpdates => _locationController.stream;

  @override
  Stream<Map<String, dynamic>> get rideStatusUpdates => _statusController.stream;

  void emitLocation(Map<String, dynamic> data) => _locationController.add(data);
  void emitStatus(Map<String, dynamic> data) => _statusController.add(data);

  @override
  void joinRide(String rideId) {}

  @override
  void leaveRide(String rideId) {}

  @override
  void disconnect() {
    _locationController.close();
    _statusController.close();
  }
}

void main() {
  group('Driver Identity & Stability Tests', () {
    test('CaptainModel.fromJson parses real driver name and ignores User/Driver/UNKNOWN placeholders', () {
      final realModel = CaptainModel.fromJson({
        'fullName': 'Usama',
        'vehicleNumber': 'DL 01 AB 1234',
        'rating': 4.9,
      });
      expect(realModel.name, equals('Usama'));
      expect(realModel.vehicleNumber, equals('DL 01 AB 1234'));

      final fallbackModel = CaptainModel.fromJson({
        'name': 'User',
        'plateNumber': 'UNKNOWN',
      });
      expect(fallbackModel.name, equals('Captain'));
      expect(fallbackModel.vehicleNumber, equals(''));

      final driverModel = CaptainModel.fromJson({
        'name': 'Driver',
        'vehicle_number': 'UNKNOWN',
      });
      expect(driverModel.name, equals('Captain'));
      expect(driverModel.vehicleNumber, equals(''));
    });

    test('DriverLocationUpdate.fromJson strips out generic User/Driver names and UNKNOWN plates', () {
      final locWithUser = DriverLocationUpdate.fromJson({
        'rideId': 'ride-1',
        'driverId': 'drv-1',
        'driverName': 'User',
        'plateNumber': 'UNKNOWN',
        'lat': 28.6139,
        'lng': 77.2090,
      });

      expect(locWithUser.driverName, isNull);
      expect(locWithUser.plateNumber, isNull);

      final locWithRealName = DriverLocationUpdate.fromJson({
        'rideId': 'ride-1',
        'driverId': 'drv-1',
        'driverName': 'Usama',
        'plateNumber': 'DL 01 AB 1234',
        'lat': 28.6139,
        'lng': 77.2090,
      });

      expect(locWithRealName.driverName, equals('Usama'));
      expect(locWithRealName.plateNumber, equals('DL 01 AB 1234'));
    });

    test('RideNotifier preserves real driver name and plate when socket location update arrives with User or UNKNOWN', () async {
      final mockRepo = FakeRideRepository();
      final initialRide = RideModel(
        rideId: 'ride-test-123',
        status: RideStatus.accepted,
        pickupAddress: 'Pickup Point',
        pickupLat: 28.6139,
        pickupLng: 77.2090,
        dropAddress: 'Drop Point',
        dropLat: 28.7041,
        dropLng: 77.1025,
        rideType: RideType.bike,
        fare: 150.0,
        captain: CaptainModel(
          id: 'drv-1',
          name: 'Usama',
          phone: '9899152923',
          rating: 4.8,
          vehicleNumber: 'DL 01 AB 1234',
          vehicleModel: 'Bike',
        ),
      );
      mockRepo.activeRide = initialRide;

      final fakeSocket = FakeSocketService();
      final container = ProviderContainer(
        overrides: [
          rideRepositoryProvider.overrideWithValue(mockRepo),
          socketServiceProvider.overrideWithValue(fakeSocket),
        ],
      );

      final notifier = container.read(rideProvider.notifier);
      // Wait for startup check to settle
      await Future.delayed(const Duration(milliseconds: 50));

      expect(container.read(rideProvider).currentRide?.captain?.name, equals('Usama'));
      expect(container.read(rideProvider).currentRide?.captain?.vehicleNumber, equals('DL 01 AB 1234'));

      // Socket emits location update with generic 'User' and 'UNKNOWN'
      fakeSocket.emitLocation({
        'rideId': 'ride-test-123',
        'driverId': 'drv-1',
        'driverName': 'User',
        'plateNumber': 'UNKNOWN',
        'lat': 28.6200,
        'lng': 77.2100,
      });

      await Future.delayed(const Duration(milliseconds: 50));

      final activeCaptain = container.read(rideProvider).currentRide?.captain;
      expect(activeCaptain?.name, equals('Usama'), reason: 'Captain name must NEVER be overwritten by "User"');
      expect(activeCaptain?.vehicleNumber, equals('DL 01 AB 1234'), reason: 'Plate number must NEVER be overwritten by "UNKNOWN"');
      expect(activeCaptain?.currentLat, equals(28.6200));
      expect(activeCaptain?.currentLng, equals(77.2100));

      notifier.stopActiveRidePolling();
      fakeSocket.disconnect();
    });
  });
}
