import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ridonova/core/network/api_response.dart';
import 'package:ridonova/core/network/api_service.dart';
import 'package:ridonova/features/home/data/models/saved_address_model.dart';
import 'package:ridonova/features/home/data/repositories/ride_repository.dart';
import 'package:ridonova/features/home/presentation/saved_places_screen.dart';

const _address = {
  'id': '5f3f9227-1f92-47d2-9e95-a3f20d891baf',
  'label': 'Home',
  'addressText': 'Nayapalli, Bhubaneswar',
  'lat': 20.29,
  'lng': 85.8,
  'isDefault': true,
};

class _FakeApi extends ApiService {
  _FakeApi(this.reply) : super(Dio());
  final dynamic reply;

  @override
  Future<ApiResponse<T>> request<T>({
    required String path,
    required ApiMethod method,
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    T Function(dynamic json)? fromJson,
  }) async => ApiResponse.success(fromJson!(reply), statusCode: 200);
}

RideRepositoryImpl _repo(dynamic data) => RideRepositoryImpl(apiService: _FakeApi({'success': true, 'data': data}));

void _expectHome(SavedAddressModel a) {
  expect(a.id, _address['id']);
  expect(a.label, 'Home');
  expect(a.addressText, 'Nayapalli, Bhubaneswar');
  expect(a.lat, 20.29);
  expect(a.isDefault, isTrue);
}

void main() {
  final listReplies = {
    'data: [...]': [_address],
    'data: {addresses: [...]}': {'addresses': [_address]},
  };
  final savedReplies = {
    'data: {...fields, address: {...}}': {..._address, 'address': _address},
    'data: {address: {...}}': {'address': _address},
  };
  final typed = SavedAddressModel(id: '', label: 'Home', addressText: 'x', lat: 1, lng: 1);

  listReplies.forEach((name, data) {
    test('saved addresses are read from $name', () async {
      _expectHome((await _repo(data).getSavedAddresses()).data!.single);
    });

    testWidgets('Favourites screen shows the saved address after reopening, $name', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [rideRepositoryProvider.overrideWithValue(_repo(data))],
          child: const MaterialApp(home: SavedPlacesScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Saved Addresses (1/5)'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Nayapalli, Bhubaneswar'), findsOneWidget);
    });
  });

  savedReplies.forEach((name, data) {
    test('new and edited address is read from $name', () async {
      _expectHome((await _repo(data).addAddress(typed)).data!);
      _expectHome((await _repo(data).updateAddress('id', typed)).data!);
    });
  });
}
