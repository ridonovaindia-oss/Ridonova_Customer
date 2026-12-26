import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ridonova/core/network/api_response.dart';
import 'package:ridonova/features/home/data/models/ride_models.dart';
import 'package:ridonova/features/home/data/models/saved_address_model.dart';
import 'package:ridonova/features/home/data/repositories/ride_repository.dart';
import 'package:ridonova/features/home/presentation/saved_places_screen.dart';
import 'package:ridonova/features/home/providers/ride_provider.dart';

SavedAddressModel _place(String label, {bool isDefault = false}) =>
    SavedAddressModel(id: 'a1', label: label, addressText: 'Nayapalli, Bhubaneswar', lat: 20.29, lng: 85.8, isDefault: isDefault);

class _FakeRepo implements RideRepository {
  _FakeRepo(this.place, {this.fail = false});
  SavedAddressModel place;
  final bool fail;
  String? updatedId;
  SavedAddressModel? sent;

  @override
  Future<ApiResponse<List<SavedAddressModel>>> getSavedAddresses() async => ApiResponse(isSuccess: true, data: [place]);

  @override
  Future<ApiResponse<SavedAddressModel>> updateAddress(String id, SavedAddressModel address) async {
    updatedId = id;
    sent = address;
    if (fail) return ApiResponse(isSuccess: false, message: 'No internet');
    place = address;
    return ApiResponse(isSuccess: true, data: address);
  }

  @override
  Future<ApiResponse<List<LocationSuggestionModel>>> searchLocations(SearchLocationRequest request) async => ApiResponse(
    isSuccess: true,
    data: [LocationSuggestionModel(placeId: 'p1', title: 'AIIMS', subtitle: 'Bhubaneswar', latitude: 20.2311, longitude: 85.7748)],
  );

  @override
  Future<ApiResponse<RideModel?>> getActiveRide() async => ApiResponse(isSuccess: true);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _openEdit(WidgetTester tester, _FakeRepo repo) async {
  // Wider than a phone because the test font is much wider than the real one
  tester.view.physicalSize = const Size(600, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [rideRepositoryProvider.overrideWithValue(repo)],
      child: const MaterialApp(home: SavedPlacesScreen()),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.edit_outlined));
  await tester.pumpAndSettle();
}

Future<void> _waitForSnackBarToClose(WidgetTester tester) async {
  for (var i = 0; i < 60; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

GoogleMap _map(WidgetTester tester) => tester.widget<GoogleMap>(find.byType(GoogleMap));

Future<void> _save(WidgetTester tester) async {
  await tester.tap(find.text('Save changes'));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('edit opens the saved address and changes only its label', (tester) async {
    final repo = _FakeRepo(_place('Home', isDefault: true));
    await _openEdit(tester, repo);
    expect(find.text('Edit favourite'), findsOneWidget);
    expect(find.text('Nayapalli, Bhubaneswar'), findsOneWidget);
    expect(_map(tester).initialCameraPosition.target, const LatLng(20.29, 85.8));

    _map(tester).onCameraIdle!(); // map finished loading, pin not moved
    await tester.pumpAndSettle();
    expect(find.text('Nayapalli, Bhubaneswar'), findsOneWidget);

    await tester.tap(find.text('Work'));
    await tester.pump();
    await _save(tester);
    expect(repo.updatedId, 'a1');
    expect(repo.sent!.label, 'Work');
    expect(repo.sent!.addressText, 'Nayapalli, Bhubaneswar');
    expect(repo.sent!.lat, 20.29);
    expect(repo.sent!.isDefault, isFalse);
    expect(find.text('Work'), findsOneWidget);
    await _waitForSnackBarToClose(tester);
  });

  testWidgets('moving the pin saves the new spot and address; default stays as it was', (tester) async {
    final repo = _FakeRepo(_place('Home'));
    await _openEdit(tester, repo);
    await tester.tapAt(const Offset(300, 100)); // finger on the map
    _map(tester).onCameraMove!(const CameraPosition(target: LatLng(20.35, 85.9)));
    _map(tester).onCameraIdle!();
    await tester.pumpAndSettle();
    await _save(tester);
    expect(repo.sent!.lat, 20.35);
    expect(repo.sent!.lng, 85.9);
    expect(repo.sent!.addressText, isNot('Nayapalli, Bhubaneswar'));
    expect(repo.sent!.isDefault, isFalse);
    await _waitForSnackBarToClose(tester);
  });

  testWidgets('map movement without a touch (map loading, zoom) never changes the saved spot', (tester) async {
    final repo = _FakeRepo(_place('Home'));
    await _openEdit(tester, repo);
    _map(tester).onCameraMove!(const CameraPosition(target: LatLng(20.291, 85.801)));
    _map(tester).onCameraIdle!();
    await tester.pumpAndSettle();
    await _save(tester);
    expect(repo.sent!.lat, 20.29);
    expect(repo.sent!.addressText, 'Nayapalli, Bhubaneswar');
    await _waitForSnackBarToClose(tester);
  });

  testWidgets('tip of the pin is exactly on the map centre that gets saved', (tester) async {
    await _openEdit(tester, _FakeRepo(_place('Home')));
    final map = tester.getRect(find.byType(GoogleMap));
    final visible = _map(tester).padding.deflateRect(map);
    final dot = tester.getCenter(find.byKey(const Key('saved_place_pin_dot')));
    expect(dot.dx, closeTo(visible.center.dx, 0.5));
    expect(dot.dy, closeTo(visible.center.dy, 0.5));
  });

  testWidgets('Search changes the favourite address, not the ride pickup or drop', (tester) async {
    final repo = _FakeRepo(_place('Home'));
    await _openEdit(tester, repo);
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Choose on Map'), findsNothing);
    await tester.enterText(find.byType(TextField), 'AIIMS');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'AIIMS'));
    await tester.pumpAndSettle();
    expect(find.text('AIIMS, Bhubaneswar'), findsOneWidget);

    _map(tester).onCameraMove!(const CameraPosition(target: LatLng(20.24, 85.77))); // camera on its way to the result
    _map(tester).onCameraIdle!();
    await tester.pumpAndSettle();
    await _save(tester);
    expect(repo.sent!.addressText, 'AIIMS, Bhubaneswar');
    expect(repo.sent!.lat, 20.2311);
    expect(repo.sent!.lng, 85.7748);
    final ride = ProviderScope.containerOf(tester.element(find.byType(SavedPlacesScreen))).read(rideProvider);
    expect(ride.dropLocation, isNull);
    expect(ride.dropAddress, isNull);
    await _waitForSnackBarToClose(tester);
  });

  testWidgets('a label outside the four choices is kept', (tester) async {
    final repo = _FakeRepo(_place('Nani Ghar'));
    await _openEdit(tester, repo);
    await _save(tester);
    expect(repo.sent!.label, 'Nani Ghar');
    await _waitForSnackBarToClose(tester);
  });

  testWidgets('going back changes nothing, and a failed save keeps the old address', (tester) async {
    final repo = _FakeRepo(_place('Home'), fail: true);
    await _openEdit(tester, repo);
    await tester.tap(find.byIcon(Icons.arrow_back).last);
    await tester.pumpAndSettle();
    expect(repo.updatedId, isNull);

    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await _save(tester);
    expect(find.text('No internet'), findsOneWidget);
    expect(find.text('Nayapalli, Bhubaneswar'), findsOneWidget);
    await _waitForSnackBarToClose(tester);
  });
}
