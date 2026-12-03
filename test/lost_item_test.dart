import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ridonova/core/constants/api_endpoints.dart';
import 'package:ridonova/core/network/api_response.dart';
import 'package:ridonova/core/network/api_service.dart';
import 'package:ridonova/core/services/socket_service.dart';
import 'package:ridonova/features/auth/data/models/auth_models.dart';
import 'package:ridonova/features/auth/data/repositories/auth_repository.dart';
import 'package:ridonova/features/auth/providers/auth_provider.dart';
import 'package:ridonova/features/home/data/models/lost_item_model.dart';
import 'package:ridonova/features/home/data/repositories/lost_item_repository.dart';
import 'package:ridonova/features/home/presentation/lost_items_screen.dart';
import 'package:ridonova/features/home/presentation/report_lost_item_screen.dart';
import 'package:ridonova/features/home/providers/lost_item_provider.dart';

class MockApiService implements ApiService {
  ApiResponse<dynamic>? nextResponse;
  String? lastPath;
  dynamic lastData;

  @override
  Future<ApiResponse<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    T Function(dynamic)? fromJson,
  }) async {
    lastPath = path;
    final resp = nextResponse!;
    if (resp.isSuccess) {
      final parsed = fromJson != null ? fromJson(resp.data) : resp.data as T;
      return ApiResponse.success(parsed, statusCode: resp.statusCode, message: resp.message);
    } else {
      return ApiResponse.failure(resp.message ?? 'Error', statusCode: resp.statusCode, errors: resp.errors);
    }
  }

  @override
  Future<ApiResponse<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    T Function(dynamic)? fromJson,
  }) async {
    lastPath = path;
    lastData = data;
    final resp = nextResponse!;
    if (resp.isSuccess) {
      final parsed = fromJson != null ? fromJson(resp.data) : resp.data as T;
      return ApiResponse.success(parsed, statusCode: resp.statusCode, message: resp.message);
    } else {
      return ApiResponse.failure(resp.message ?? 'Error', statusCode: resp.statusCode, errors: resp.errors);
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeSocketService extends SocketService {
  final _testLostItemController = StreamController<Map<String, dynamic>>.broadcast();

  @override
  Stream<Map<String, dynamic>> get lostItemUpdates => _testLostItemController.stream;

  void emitLostItemUpdate(Map<String, dynamic> data) {
    _testLostItemController.add(data);
  }

  @override
  void dispose() {
    _testLostItemController.close();
    super.dispose();
  }
}

class MockLostItemRepository implements LostItemRepository {
  List<LostItemModel> items = [];
  bool shouldFailReport = false;
  String? reportErrorMessage;

  @override
  Future<ApiResponse<LostItemModel>> reportLostItem({
    required String rideId,
    required String description,
    String? category,
    String? contactPhone,
  }) async {
    if (shouldFailReport) {
      return ApiResponse.failure(reportErrorMessage ?? 'Failed to report item', statusCode: 400);
    }
    final newItem = LostItemModel(
      id: 'lost-${DateTime.now().millisecondsSinceEpoch}',
      rideId: rideId,
      description: description,
      category: LostItemCategory.fromString(category),
      contactPhone: contactPhone,
      status: LostItemStatus.reported,
      reportedAt: DateTime.now().toIso8601String(),
    );
    items.insert(0, newItem);
    return ApiResponse.success(newItem, statusCode: 201, message: 'Lost item reported successfully.');
  }

  @override
  Future<ApiResponse<List<LostItemModel>>> getLostItems() async {
    return ApiResponse.success(List.from(items), statusCode: 200);
  }

  @override
  Future<ApiResponse<LostItemModel>> confirmItemReturned({
    required String lostItemId,
    String? note,
  }) async {
    final idx = items.indexWhere((e) => e.id == lostItemId);
    final updated = idx != -1
        ? items[idx].copyWith(status: LostItemStatus.returned, driverFound: true)
        : LostItemModel(
            id: lostItemId,
            rideId: '',
            description: '',
            status: LostItemStatus.returned,
            driverFound: true,
          );
    if (idx != -1) {
      items[idx] = updated;
    }
    return ApiResponse.success(updated, statusCode: 200, message: 'Item return confirmed!');
  }
}

void main() {
  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('razorpay_flutter'),
      (methodCall) async => null,
    );
  });

  group('LostItemCategory Enum Tests', () {
    test('apiValue matches backend expected strings', () {
      expect(LostItemCategory.phone.apiValue, 'phone');
      expect(LostItemCategory.wallet.apiValue, 'wallet');
      expect(LostItemCategory.keys.apiValue, 'keys');
      expect(LostItemCategory.bag.apiValue, 'bag');
      expect(LostItemCategory.electronics.apiValue, 'electronics');
      expect(LostItemCategory.clothing.apiValue, 'clothing');
      expect(LostItemCategory.documents.apiValue, 'documents');
      expect(LostItemCategory.other.apiValue, 'other');
    });

    test('emoji and label are present for all categories', () {
      for (final cat in LostItemCategory.values) {
        expect(cat.emoji.isNotEmpty, true);
        expect(cat.label.isNotEmpty, true);
      }
    });

    test('fromString parses exact and fuzzy strings gracefully', () {
      expect(LostItemCategory.fromString('phone'), LostItemCategory.phone);
      expect(LostItemCategory.fromString('MOBILE PHONE'), LostItemCategory.phone);
      expect(LostItemCategory.fromString('wallet'), LostItemCategory.wallet);
      expect(LostItemCategory.fromString('purse'), LostItemCategory.wallet);
      expect(LostItemCategory.fromString('keys'), LostItemCategory.keys);
      expect(LostItemCategory.fromString('house key'), LostItemCategory.keys);
      expect(LostItemCategory.fromString('bag'), LostItemCategory.bag);
      expect(LostItemCategory.fromString('backpack'), LostItemCategory.bag);
      expect(LostItemCategory.fromString('electronics'), LostItemCategory.electronics);
      expect(LostItemCategory.fromString('laptop'), LostItemCategory.electronics);
      expect(LostItemCategory.fromString('clothing'), LostItemCategory.clothing);
      expect(LostItemCategory.fromString('jacket'), LostItemCategory.clothing);
      expect(LostItemCategory.fromString('documents'), LostItemCategory.documents);
      expect(LostItemCategory.fromString('passport'), LostItemCategory.documents);
      expect(LostItemCategory.fromString('other'), LostItemCategory.other);
      expect(LostItemCategory.fromString(null), LostItemCategory.other);
      expect(LostItemCategory.fromString('unknown_widget_xyz'), LostItemCategory.other);
    });
  });

  group('LostItemStatus Enum Tests', () {
    test('apiValue and stepIndex mappings', () {
      expect(LostItemStatus.reported.apiValue, 'reported');
      expect(LostItemStatus.reported.stepIndex, 1);
      expect(LostItemStatus.driverFound.apiValue, 'driver_found');
      expect(LostItemStatus.driverFound.stepIndex, 3);
      expect(LostItemStatus.driverNotFound.apiValue, 'driver_not_found');
      expect(LostItemStatus.driverNotFound.stepIndex, 3);
      expect(LostItemStatus.returned.apiValue, 'returned');
      expect(LostItemStatus.returned.stepIndex, 4);
      expect(LostItemStatus.closed.apiValue, 'closed');
      expect(LostItemStatus.closed.stepIndex, 4);
    });

    test('fromString parses various status strings', () {
      expect(LostItemStatus.fromString('reported'), LostItemStatus.reported);
      expect(LostItemStatus.fromString('driver_found'), LostItemStatus.driverFound);
      expect(LostItemStatus.fromString('found'), LostItemStatus.driverFound);
      expect(LostItemStatus.fromString('driver_not_found'), LostItemStatus.driverNotFound);
      expect(LostItemStatus.fromString('not_found'), LostItemStatus.driverNotFound);
      expect(LostItemStatus.fromString('returned'), LostItemStatus.returned);
      expect(LostItemStatus.fromString('closed'), LostItemStatus.closed);
      expect(LostItemStatus.fromString(null), LostItemStatus.reported);
      expect(LostItemStatus.fromString('pending'), LostItemStatus.reported);
    });
  });

  group('LostItemModel Unit Tests', () {
    test('parses complete backend JSON payload with nested driver object', () {
      final json = {
        'id': 'lost-101',
        'rideId': 'RIDE-999',
        'riderId': 'usr-rider-1',
        'driverId': 'usr-driver-2',
        'driverName': 'Rajesh Kumar',
        'driverPhone': '9876543210',
        'vehiclePlate': 'DL 01 AB 1234',
        'category': 'phone',
        'description': 'Black iPhone 13 with silicone case',
        'contactPhone': '9899152923',
        'status': 'reported',
        'driverFound': false,
        'driverNote': null,
        'adminNote': null,
        'pickupAddress': 'Connaught Place',
        'dropoffAddress': 'Saket Metro',
        'reportedAt': '2026-11-15T12:00:00.000Z',
      };

      final model = LostItemModel.fromJson(json);

      expect(model.id, 'lost-101');
      expect(model.rideId, 'RIDE-999');
      expect(model.riderId, 'usr-rider-1');
      expect(model.driverId, 'usr-driver-2');
      expect(model.driverName, 'Rajesh Kumar');
      expect(model.driverPhone, '9876543210');
      expect(model.vehiclePlate, 'DL 01 AB 1234');
      expect(model.category, LostItemCategory.phone);
      expect(model.description, 'Black iPhone 13 with silicone case');
      expect(model.contactPhone, '9899152923');
      expect(model.status, LostItemStatus.reported);
      expect(model.isReported, true);
      expect(model.isDriverFound, false);
      expect(model.isDriverNotFound, false);
      expect(model.pickupAddress, 'Connaught Place');
      expect(model.dropoffAddress, 'Saket Metro');
    });

    test('toJson and copyWith work accurately', () {
      const model = LostItemModel(
        id: 'lost-1',
        rideId: 'ride-1',
        description: 'Set of house keys',
        category: LostItemCategory.keys,
        status: LostItemStatus.reported,
      );

      final json = model.toJson();
      expect(json['id'], 'lost-1');
      expect(json['category'], 'keys');
      expect(json['description'], 'Set of house keys');
      expect(json['status'], 'reported');

      final updated = model.copyWith(
        status: LostItemStatus.driverFound,
        driverFound: true,
        driverNote: 'Found keys under driver seat',
      );

      expect(updated.id, 'lost-1');
      expect(updated.status, LostItemStatus.driverFound);
      expect(updated.isDriverFound, true);
      expect(updated.driverNote, 'Found keys under driver seat');
    });
  });

  group('LostItemRepositoryImpl Unit Tests', () {
    late MockApiService mockApi;
    late LostItemRepository repository;

    setUp(() {
      mockApi = MockApiService();
      repository = LostItemRepositoryImpl(apiService: mockApi);
    });

    test('reportLostItem posts correct payload to API endpoint', () async {
      mockApi.nextResponse = ApiResponse.success(
        {
          'success': true,
          'data': {
            'id': 'lost-888',
            'rideId': 'ride-555',
            'category': 'wallet',
            'description': 'Brown leather wallet',
            'contactPhone': '9876543210',
            'status': 'reported',
          },
        },
        statusCode: 201,
        message: 'Lost item reported successfully.',
      );

      final result = await repository.reportLostItem(
        rideId: 'ride-555',
        description: 'Brown leather wallet',
        category: 'wallet',
        contactPhone: '9876543210',
      );

      expect(result.isSuccess, true);
      expect(result.data?.id, 'lost-888');
      expect(result.data?.category, LostItemCategory.wallet);
      expect(mockApi.lastPath, ApiEndpoints.riderReportLostItem('ride-555'));
      expect(mockApi.lastData['description'], 'Brown leather wallet');
      expect(mockApi.lastData['category'], 'wallet');
      expect(mockApi.lastData['contactPhone'], '9876543210');
    });

    test('getLostItems parses nested data.items array', () async {
      mockApi.nextResponse = ApiResponse.success(
        {
          'success': true,
          'data': {
            'items': [
              {
                'id': 'lost-1',
                'rideId': 'ride-1',
                'description': 'iPhone 13',
                'category': 'phone',
                'status': 'driver_found',
                'driverFound': true,
              },
            ],
            'total': 1,
          },
        },
        statusCode: 200,
      );

      final result = await repository.getLostItems();
      expect(result.isSuccess, true);
      expect(result.data?.length, 1);
      expect(result.data?.first.id, 'lost-1');
      expect(result.data?.first.isDriverFound, true);
      expect(mockApi.lastPath, ApiEndpoints.riderLostItems);
    });
  });

  group('LostItemNotifier & Socket Updates Tests', () {
    late MockLostItemRepository mockRepo;
    late FakeSocketService fakeSocket;

    setUp(() {
      mockRepo = MockLostItemRepository();
      fakeSocket = FakeSocketService();
    });

    tearDown(() {
      fakeSocket.dispose();
    });

    test('loadLostItems populates state with items', () async {
      mockRepo.items = [
        const LostItemModel(
          id: 'lost-10',
          rideId: 'ride-10',
          description: 'Backpack',
          category: LostItemCategory.bag,
          status: LostItemStatus.reported,
        ),
      ];

      final notifier = LostItemNotifier(mockRepo, fakeSocket);
      await Future.delayed(Duration.zero);

      expect(notifier.state.items.length, 1);
      expect(notifier.state.items.first.id, 'lost-10');
      expect(notifier.state.isLoading, false);
      notifier.dispose();
    });

    test('reportLostItem prepends new item and sets successMessage', () async {
      final notifier = LostItemNotifier(mockRepo, fakeSocket);
      await Future.delayed(Duration.zero);

      final success = await notifier.reportLostItem(
        rideId: 'ride-20',
        description: 'Office Laptop bag with ID card',
        category: 'bag',
        contactPhone: '9876543210',
      );

      expect(success, true);
      expect(notifier.state.items.length, 1);
      expect(notifier.state.items.first.rideId, 'ride-20');
      expect(notifier.state.successMessage?.isNotEmpty, true);
      notifier.dispose();
    });

    test('handleSocketUpdate updates existing item when Captain marks found', () async {
      mockRepo.items = [
        const LostItemModel(
          id: 'lost-30',
          rideId: 'ride-30',
          description: 'Blue umbrella',
          category: LostItemCategory.other,
          status: LostItemStatus.reported,
        ),
      ];

      final notifier = LostItemNotifier(mockRepo, fakeSocket);
      await Future.delayed(Duration.zero);

      fakeSocket.emitLostItemUpdate({
        'id': 'lost-30',
        'rideId': 'ride-30',
        'status': 'driver_found',
        'driverFound': true,
        'driverNote': 'Found in boot of car!',
      });
      await Future.delayed(Duration.zero);

      expect(notifier.state.items.length, 1);
      final item = notifier.state.items.first;
      expect(item.status, LostItemStatus.driverFound);
      expect(item.isDriverFound, true);
      expect(item.driverNote, 'Found in boot of car!');
      notifier.dispose();
    });
  });

  group('ReportLostItemScreen Widget Tests', () {
    testWidgets('renders all form fields, category chips and validates description length', (tester) async {
      final mockRepo = MockLostItemRepository();
      final fakeSocket = FakeSocketService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            lostItemRepositoryProvider.overrideWithValue(mockRepo),
            socketServiceProvider.overrideWithValue(fakeSocket),
            authProvider.overrideWith((ref) => AuthNotifierMock()),
          ],
          child: const MaterialApp(
            home: ReportLostItemScreen(
              rideId: 'RIDE-1234',
              pickupAddress: 'Connaught Place, Delhi',
              dropAddress: 'Saket District Centre, Delhi',
              driverName: 'Rajesh Kumar',
              vehiclePlate: 'DL 01 AB 1234',
              createdAt: '2026-11-15T12:00:00.000Z',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Trip details are visible
      expect(find.text('Report Lost Item'), findsOneWidget);
      expect(find.textContaining('RIDE-1234'), findsOneWidget);
      expect(find.text('Captain Rajesh Kumar'), findsOneWidget);

      // Category chips are visible
      expect(find.textContaining('Mobile / Phone'), findsOneWidget);
      expect(find.textContaining('Wallet / Purse'), findsOneWidget);

      // Verify submit button is present
      final submitButton = find.text('Submit Lost Item Report');
      expect(submitButton, findsOneWidget);

      // Scroll to submit button and tap with empty description to trigger validation
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      // Form validation error should appear
      expect(find.text('Please describe the lost item'), findsOneWidget);

      // Enter description with less than 5 characters
      final descriptionField = find.byType(TextFormField).first;
      await tester.ensureVisible(descriptionField);
      await tester.enterText(descriptionField, 'abc');
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(find.text('Description must be at least 5 characters'), findsOneWidget);

      // Enter valid description
      await tester.enterText(descriptionField, 'Left my black Samsung Galaxy phone on the back seat.');
      await tester.pumpAndSettle();

      // Scroll to submit button and tap again
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      // Screen transitions to LostItemsScreen after successful submission
      expect(find.text('Lost & Found Items'), findsOneWidget);

      fakeSocket.dispose();
    });
  });

  group('LostItemsScreen Widget Tests', () {
    testWidgets('shows empty state when no items reported', (tester) async {
      final mockRepo = MockLostItemRepository();
      final fakeSocket = FakeSocketService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            lostItemRepositoryProvider.overrideWithValue(mockRepo),
            socketServiceProvider.overrideWithValue(fakeSocket),
          ],
          child: const MaterialApp(
            home: LostItemsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Lost & Found Items'), findsOneWidget);
      expect(find.text('No Lost Items Reported'), findsOneWidget);

      fakeSocket.dispose();
    });

    testWidgets('renders items with status badges, Captain note, Call Captain and Support buttons', (tester) async {
      final mockRepo = MockLostItemRepository();
      final fakeSocket = FakeSocketService();

      mockRepo.items = [
        const LostItemModel(
          id: 'lost-1',
          rideId: 'RIDE-100',
          driverName: 'Vikram Singh',
          driverPhone: '9876543210',
          vehiclePlate: 'DL 04 EF 5678',
          category: LostItemCategory.phone,
          description: 'Silver iPhone 14 Pro Max',
          status: LostItemStatus.driverFound,
          driverFound: true,
          driverNote: 'Found phone between seat cushions. Call me to collect.',
          pickupAddress: 'Sector 18, Noida',
          dropoffAddress: 'Cyber City, Gurugram',
        ),
        const LostItemModel(
          id: 'lost-2',
          rideId: 'RIDE-200',
          driverName: 'Amit Verma',
          driverPhone: '9811223344',
          category: LostItemCategory.keys,
          description: 'House keys on red keychain',
          status: LostItemStatus.driverNotFound,
          driverFound: false,
          driverNote: 'Checked thoroughly, could not find any keys.',
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            lostItemRepositoryProvider.overrideWithValue(mockRepo),
            socketServiceProvider.overrideWithValue(fakeSocket),
          ],
          child: const MaterialApp(
            home: LostItemsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Lost & Found Items'), findsOneWidget);
      expect(find.text('Silver iPhone 14 Pro Max'), findsOneWidget);
      expect(find.text('FOUND BY CAPTAIN'), findsOneWidget);
      expect(find.text('Captain Found Your Item!'), findsOneWidget);
      expect(find.textContaining('Call Captain (9876543210)'), findsOneWidget);
      expect(find.text('Mark Item as Received'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Contact Support Team'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('House keys on red keychain'), findsOneWidget);
      expect(find.text('Not Found'), findsAtLeastNWidgets(1));
      expect(find.text('Contact Support Team'), findsOneWidget);

      fakeSocket.dispose();
    });
  });
}

class FakeAuthRepo implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
  @override
  Future<String?> getSavedToken() async => 'fake_token';
  @override
  Future<bool> getSavedIsNewUser() async => false;
  @override
  Future<ApiResponse<UserModel>> getUserProfile() async =>
      ApiResponse.success(UserModel(id: 'user_1', phone: '9876543210', fullName: 'Test Rider'), statusCode: 200);
}

class AuthNotifierMock extends AuthNotifier {
  AuthNotifierMock() : super(FakeAuthRepo()) {
    state = AuthState(
      user: UserModel(
        id: 'user_1',
        phone: '9876543210',
        fullName: 'Test Rider',
      ),
    );
  }
}
