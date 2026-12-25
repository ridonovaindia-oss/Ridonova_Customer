import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ridonova/core/network/api_response.dart';
import 'package:ridonova/core/network/api_service.dart';
import 'package:ridonova/features/home/data/models/ride_models.dart';
import 'package:ridonova/features/home/data/repositories/ride_repository.dart';
import 'package:ridonova/features/home/presentation/widgets/book_for_someone_else_sheet.dart';
import 'package:ridonova/features/home/providers/ride_provider.dart';

const _pooja = {'id': 'pass_1', 'name': 'Pooja', 'phone': '+919876543210', 'relation': 'Friend'};

class _FakeApi extends ApiService {
  _FakeApi(this.listData) : super(Dio());
  final dynamic listData;
  Map<String, dynamic> saved = _pooja;

  @override
  Future<ApiResponse<T>> request<T>({
    required String path,
    required ApiMethod method,
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    T Function(dynamic json)? fromJson,
  }) async {
    final reply = method == ApiMethod.get ? listData : {'passenger': saved};
    return ApiResponse.success(fromJson!({'success': true, 'data': reply}), statusCode: 200);
  }
}

void main() {
  final listReplies = {
    'data: [...]': [_pooja],
    'data: {passengers: [...]}': {'passengers': [_pooja], 'total': 1},
  };

  listReplies.forEach((name, data) {
    testWidgets('saved passenger shows in the sheet and fills the form, $name', (tester) async {
      final container = ProviderContainer(
        overrides: [rideRepositoryProvider.overrideWithValue(RideRepositoryImpl(apiService: _FakeApi(data)))],
      );
      addTearDown(container.dispose);
      container.read(rideProvider.notifier).setBookingForSomeoneElse(isForSomeoneElse: true);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: Scaffold(body: BookForSomeoneElseSheet())),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pooja (Friend)'), findsOneWidget);

      await tester.tap(find.text('Pooja (Friend)'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'Pooja'), findsOneWidget);
      expect(find.widgetWithText(TextField, '9876543210'), findsOneWidget);
    });
  });

  test('saving the same number again updates the passenger instead of adding a second one', () async {
    final api = _FakeApi([_pooja]);
    final container = ProviderContainer(overrides: [rideRepositoryProvider.overrideWithValue(RideRepositoryImpl(apiService: api))]);
    addTearDown(container.dispose);
    final notifier = container.read(rideProvider.notifier);
    await notifier.fetchSavedPassengers();

    api.saved = {..._pooja, 'name': 'Pooja Sharma'};
    await notifier.addSavedPassenger(SavedPassengerModel(id: '', name: 'Pooja Sharma', phone: '9876543210'));
    expect(container.read(rideProvider).savedPassengers.map((p) => p.name), ['Pooja Sharma']);
  });
}
