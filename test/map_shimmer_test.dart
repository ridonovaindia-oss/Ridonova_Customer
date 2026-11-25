import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ridonova/core/theme/app_theme.dart';
import 'package:ridonova/features/home/data/models/ride_models.dart';
import 'package:ridonova/features/home/presentation/widgets/map_shimmer_loading.dart';
import 'package:ridonova/features/home/providers/ride_provider.dart';
import 'package:ridonova/features/map/presentation/map_view.dart';

class _TestRideNotifier extends StateNotifier<RideState>
    implements RideNotifier {
  _TestRideNotifier([RideState? initial]) : super(initial ?? const RideState());

  @override
  void setFetchingLocation(bool isFetching) {
    state = state.copyWith(isFetchingLocation: isFetching);
  }

  void completeLocationFetch({
    LatLng location = const LatLng(28.5355, 77.3910),
    String address = 'Sector 62, Noida, UP',
  }) {
    state = state.copyWith(
      pickupLocation: location,
      pickupAddress: address,
      isFetchingLocation: false,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'MapShimmerLoading renders map skeleton and radar pulse cleanly',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: SizedBox.expand(child: MapShimmerLoading()),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(MapShimmerLoading), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);
    },
  );

  testWidgets(
    'MapViewWidget shows shimmer on cold start until initial location is fetched, then stays hidden on subsequent drags',
    (tester) async {
      final notifier = _TestRideNotifier();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [rideProvider.overrideWith((ref) => notifier)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: MapViewWidget()),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 100));

      // Initially: location is not fetched -> shimmer opacity is 1.0 and intercepts touches
      final initialOpacity = tester.widget<AnimatedOpacity>(
        find.byType(AnimatedOpacity),
      );
      expect(initialOpacity.opacity, 1.0);
      expect(find.byType(MapShimmerLoading), findsOneWidget);

      // Complete initial GPS & address fetch
      notifier.completeLocationFetch();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      // Shimmer should fade out smoothly (opacity 0.0)
      final fetchedOpacity = tester.widget<AnimatedOpacity>(
        find.byType(AnimatedOpacity),
      );
      expect(fetchedOpacity.opacity, 0.0);

      // Simulate user dragging map later (sets isFetchingLocation = true)
      notifier.setFetchingLocation(true);
      await tester.pump();

      // Full map shimmer must NOT reappear when dragging after initial location was fetched
      final draggingOpacity = tester.widget<AnimatedOpacity>(
        find.byType(AnimatedOpacity),
      );
      expect(draggingOpacity.opacity, 0.0);
    },
  );

  testWidgets(
    'MapViewWidget skips map shimmer when an active ride already exists on startup',
    (tester) async {
      final notifier = _TestRideNotifier(
        RideState(
          currentRide: RideModel(
            rideId: 'RIDE-101',
            status: RideStatus.accepted,
            pickupAddress: 'Sector 62, Noida',
            pickupLat: 28.6279,
            pickupLng: 77.3649,
            dropAddress: 'Connaught Place',
            dropLat: 28.6315,
            dropLng: 77.2167,
            rideType: RideType.cab,
            fare: 250.0,
          ),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [rideProvider.overrideWith((ref) => notifier)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: MapViewWidget()),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 100));

      final activeRideOpacity = tester.widget<AnimatedOpacity>(
        find.byType(AnimatedOpacity),
      );
      expect(activeRideOpacity.opacity, 0.0);
    },
  );
}
