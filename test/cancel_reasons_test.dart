import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ridonova/core/constants/api_endpoints.dart';
import 'package:ridonova/core/network/api_response.dart';
import 'package:ridonova/core/network/api_service.dart';
import 'package:ridonova/core/services/socket_service.dart';
import 'package:ridonova/features/home/data/models/ride_models.dart';
import 'package:ridonova/features/home/data/repositories/ride_repository.dart';
import 'package:ridonova/features/home/presentation/widgets/cancel_ride_bottom_sheet.dart';
import 'package:ridonova/features/home/providers/ride_provider.dart';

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

class MockRideRepository implements RideRepository {
  List<CancelReasonModel> reasons = [];
  bool getReasonsFails = false;
  CancelRideRequest? lastCancelRequest;
  String? lastCancelledRideId;

  @override
  Future<ApiResponse<RideModel?>> getActiveRide() async {
    return ApiResponse.success(null, statusCode: 200);
  }

  @override
  Future<ApiResponse<List<CancelReasonModel>>> getCancelReasons() async {
    if (getReasonsFails) {
      return ApiResponse.failure('Network error', statusCode: 500);
    }
    return ApiResponse.success(List.from(reasons), statusCode: 200);
  }

  @override
  Future<ApiResponse<bool>> cancelRideWithReason(String rideId, CancelRideRequest request) async {
    lastCancelledRideId = rideId;
    lastCancelRequest = request;
    return ApiResponse.success(true, statusCode: 200);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('razorpay_flutter'),
      (methodCall) async => null,
    );
  });

  group('CancelReasonModel & CancelRideRequest Tests', () {
    test('CancelReasonModel parses json and serializes correctly', () {
      final json = {
        'code': 'driver_delayed',
        'label': 'Captain is taking too long to arrive',
      };

      final model = CancelReasonModel.fromJson(json);
      expect(model.code, 'driver_delayed');
      expect(model.label, 'Captain is taking too long to arrive');

      final serialized = model.toJson();
      expect(serialized['code'], 'driver_delayed');
      expect(serialized['label'], 'Captain is taking too long to arrive');
    });

    test('CancelRideRequest serializes with and without code', () {
      final reqWithCode = CancelRideRequest(
        reason: 'Captain is taking too long to arrive',
        code: 'driver_delayed',
      );
      final json1 = reqWithCode.toJson();
      expect(json1['reason'], 'Captain is taking too long to arrive');
      expect(json1['code'], 'driver_delayed');

      final reqWithoutCode = CancelRideRequest(
        reason: 'Changed my mind',
      );
      final json2 = reqWithoutCode.toJson();
      expect(json2['reason'], 'Changed my mind');
      expect(json2.containsKey('code'), false);
    });
  });

  group('RideRepositoryImpl.getCancelReasons Tests', () {
    late MockApiService mockApi;
    late RideRepositoryImpl repository;

    setUp(() {
      mockApi = MockApiService();
      repository = RideRepositoryImpl(apiService: mockApi);
    });

    test('parses backend JSON data array cleanly', () async {
      mockApi.nextResponse = ApiResponse.success(
        {
          'success': true,
          'status': 'success',
          'message': 'Rider cancellation reasons retrieved successfully.',
          'data': [
            {'code': 'driver_delayed', 'label': 'Captain is taking too long to arrive'},
            {'code': 'driver_asked_cancel', 'label': 'Captain requested to cancel'},
            {'code': 'other', 'label': 'Other reason'},
          ],
        },
        statusCode: 200,
      );

      final result = await repository.getCancelReasons();

      expect(result.isSuccess, true);
      expect(result.data?.length, 3);
      expect(result.data?[0].code, 'driver_delayed');
      expect(result.data?[0].label, 'Captain is taking too long to arrive');
      expect(mockApi.lastPath, ApiEndpoints.riderCancelReasons);
    });

    test('parses direct List JSON cleanly', () async {
      mockApi.nextResponse = ApiResponse.success(
        [
          {'code': 'wrong_address', 'label': 'Entered wrong pickup location'},
          {'code': 'change_of_plans', 'label': 'Change of plans'},
        ],
        statusCode: 200,
      );

      final result = await repository.getCancelReasons();

      expect(result.isSuccess, true);
      expect(result.data?.length, 2);
      expect(result.data?[0].code, 'wrong_address');
    });
  });

  group('cancelReasonsProvider Tests', () {
    test('returns default fallback reasons when repository call fails', () async {
      final mockRepo = MockRideRepository();
      mockRepo.getReasonsFails = true;

      final container = ProviderContainer(
        overrides: [
          rideRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      final reasons = await container.read(cancelReasonsProvider.future);
      expect(reasons.isNotEmpty, true);
      expect(reasons.any((r) => r.code == 'driver_delayed'), true);
      expect(reasons.any((r) => r.code == 'other'), true);
    });
  });

  group('RideNotifier.cancelActiveRide Tests', () {
    test('sends reason and code to repository', () async {
      final mockRepo = MockRideRepository();
      final socketService = SocketService();

      final container = ProviderContainer(
        overrides: [
          rideRepositoryProvider.overrideWithValue(mockRepo),
          socketServiceProvider.overrideWithValue(socketService),
        ],
      );
      addTearDown(() {
        socketService.dispose();
        container.dispose();
      });

      final notifier = container.read(rideProvider.notifier);
      final success = await notifier.cancelActiveRide(
        'RIDE-999',
        reason: 'Captain asked to cancel',
        code: 'driver_asked_cancel',
      );

      expect(success, true);
      expect(mockRepo.lastCancelledRideId, 'RIDE-999');
      expect(mockRepo.lastCancelRequest?.reason, 'Captain asked to cancel');
      expect(mockRepo.lastCancelRequest?.code, 'driver_asked_cancel');
    });
  });

  group('CancelRideBottomSheet Widget Tests', () {
    testWidgets('renders reasons, manages selection, displays custom other input, and submits reason', (tester) async {
      final mockRepo = MockRideRepository();
      mockRepo.reasons = [
        const CancelReasonModel(code: 'driver_delayed', label: 'Captain is taking too long to arrive'),
        const CancelReasonModel(code: 'wrong_address', label: 'Entered wrong pickup or drop location'),
        const CancelReasonModel(code: 'other', label: 'Other reason'),
      ];

      CancelReasonModel? returnedReason;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            rideRepositoryProvider.overrideWithValue(mockRepo),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () async {
                      returnedReason = await CancelRideBottomSheet.show(context);
                    },
                    child: const Text('Open Cancel Sheet'),
                  );
                },
              ),
            ),
          ),
        ),
      );

      // Open the bottom sheet
      await tester.tap(find.text('Open Cancel Sheet'));
      await tester.pumpAndSettle();

      // Verify header and reasons are rendered
      expect(find.text('Cancel Ride?'), findsOneWidget);
      expect(find.text('Captain is taking too long to arrive'), findsOneWidget);
      expect(find.text('Entered wrong pickup or drop location'), findsOneWidget);
      expect(find.text('Other reason'), findsOneWidget);
      expect(find.text("Don't Cancel"), findsOneWidget);
      expect(find.text('Cancel Ride'), findsOneWidget);

      // Initially, Cancel Ride button should be disabled (onPressed == null)
      final cancelRideButtonBefore = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Cancel Ride'),
      );
      expect(cancelRideButtonBefore.onPressed, isNull);

      // Select 'Captain is taking too long to arrive'
      await tester.tap(find.text('Captain is taking too long to arrive'));
      await tester.pumpAndSettle();

      // Now Cancel Ride button is enabled
      final cancelRideButtonAfter = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Cancel Ride'),
      );
      expect(cancelRideButtonAfter.onPressed, isNotNull);

      // Select 'Other reason' -> Should reveal text field
      await tester.tap(find.text('Other reason'));
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsOneWidget);

      // Enter custom text
      await tester.enterText(find.byType(TextField), 'AC was not working');
      await tester.pumpAndSettle();

      // Tap 'Cancel Ride'
      await tester.tap(find.widgetWithText(ElevatedButton, 'Cancel Ride'));
      await tester.pumpAndSettle();

      // Bottom sheet should be dismissed, and returnedReason should have code: 'other' and label: 'AC was not working'
      expect(returnedReason, isNotNull);
      expect(returnedReason?.code, 'other');
      expect(returnedReason?.label, 'AC was not working');
    });

    testWidgets('dismisses with null when Don\'t Cancel is pressed', (tester) async {
      final mockRepo = MockRideRepository();
      mockRepo.reasons = [
        const CancelReasonModel(code: 'change_of_plans', label: 'Change of plans'),
      ];

      CancelReasonModel? returnedReason = const CancelReasonModel(code: 'initial', label: 'initial');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            rideRepositoryProvider.overrideWithValue(mockRepo),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () async {
                      returnedReason = await CancelRideBottomSheet.show(context);
                    },
                    child: const Text('Open Cancel Sheet'),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Cancel Sheet'));
      await tester.pumpAndSettle();

      // Tap "Don't Cancel"
      await tester.tap(find.text("Don't Cancel"));
      await tester.pumpAndSettle();

      // Result should be null
      expect(returnedReason, isNull);
    });
  });
}
