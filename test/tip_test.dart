import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ridonova/core/network/api_response.dart';
import 'package:ridonova/core/network/api_service.dart';
import 'package:ridonova/features/home/data/models/ride_models.dart';
import 'package:ridonova/features/home/data/models/tip_model.dart';
import 'package:ridonova/features/home/data/repositories/ride_repository.dart';
import 'package:ridonova/features/home/presentation/tabs/my_rides_tab.dart';
import 'package:ridonova/features/home/presentation/widgets/tip_captain_bottom_sheet.dart';
import 'package:ridonova/features/home/providers/ride_provider.dart';
import 'package:ridonova/features/home/providers/tip_provider.dart';
import 'package:ridonova/features/home/providers/wallet_provider.dart';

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
      return ApiResponse.success(parsed, statusCode: resp.statusCode);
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
      return ApiResponse.success(parsed, statusCode: resp.statusCode);
    } else {
      return ApiResponse.failure(resp.message ?? 'Error', statusCode: resp.statusCode, errors: resp.errors);
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('razorpay_flutter'),
      (MethodCall methodCall) async => null,
    );
  });

  group('RideTipStatusModel Tests', () {
    test('parses tip status JSON accurately', () {
      final json = {
        'success': true,
        'data': {
          'rideId': 'ride_123',
          'hasTipped': false,
          'tipAmount': 0,
          'canTip': true,
          'minAllowed': 10,
          'maxAllowed': 500,
          'suggestedAmounts': [10, 20, 50, 100],
        }
      };

      final status = RideTipStatusModel.fromJson(json);

      expect(status.rideId, 'ride_123');
      expect(status.hasTipped, false);
      expect(status.tipAmount, 0.0);
      expect(status.canTip, true);
      expect(status.minAllowed, 10.0);
      expect(status.maxAllowed, 500.0);
      expect(status.suggestedAmounts, [10.0, 20.0, 50.0, 100.0]);

      final serialized = status.toJson();
      expect(serialized['rideId'], 'ride_123');
      expect(serialized['canTip'], true);
    });

    test('detects tipped ride with amount and method', () {
      final json = {
        'rideId': 'ride_456',
        'hasTipped': true,
        'tipAmount': 50.0,
        'method': 'wallet',
        'canTip': false,
      };

      final status = RideTipStatusModel.fromJson(json);
      expect(status.hasTipped, true);
      expect(status.tipAmount, 50.0);
      expect(status.method, 'wallet');
      expect(status.canTip, false);
    });
  });

  group('SendTipResult Tests', () {
    test('parses instant wallet tip success', () {
      final json = {
        'success': true,
        'message': '₹50 tip sent to Captain successfully!',
        'data': {
          'rideId': 'ride_123',
          'tipAmount': 50,
          'method': 'wallet',
          'status': 'paid',
          'riderWalletBalance': 180.50,
          'driverName': 'Rajesh Kumar',
          'paidAt': '2026-11-15T12:30:00.000Z',
        }
      };

      final result = SendTipResult.fromJson(json);

      expect(result.isSuccess, true);
      expect(result.requiresPayment, false);
      expect(result.tipAmount, 50.0);
      expect(result.method, 'wallet');
      expect(result.newWalletBalance, 180.50);
      expect(result.driverName, 'Rajesh Kumar');
      expect(result.message, contains('₹50 tip sent'));
      expect(result.needsTopUp, false);
    });

    test('parses online Razorpay order response', () {
      final json = {
        'success': true,
        'requiresPayment': true,
        'data': {
          'orderId': 'order_xyz123',
          'amount': 50,
          'currency': 'INR',
          'keyId': 'rzp_live_test123',
          'rideId': 'ride_123',
          'driverName': 'Rajesh Kumar',
        }
      };

      final result = SendTipResult.fromJson(json);

      expect(result.isSuccess, true);
      expect(result.requiresPayment, true);
      expect(result.orderId, 'order_xyz123');
      expect(result.keyId, 'rzp_live_test123');
      expect(result.tipAmount, 50.0);
      expect(result.method, 'online');
    });

    test('parses insufficient balance error with needsTopUp', () {
      final json = {
        'success': false,
        'message': 'Insufficient wallet balance. Please recharge or pay online.',
        'errors': {
          'needsTopUp': true,
          'currentBalance': 20.0,
          'requiredAmount': 50.0,
        }
      };

      final result = SendTipResult.fromJson(json);

      expect(result.isSuccess, false);
      expect(result.needsTopUp, true);
      expect(result.currentWalletBalance, 20.0);
      expect(result.requiredWalletAmount, 50.0);
      expect(result.errorMessage, contains('Insufficient wallet balance'));
    });
  });

  group('RideRepository Tip API Integration Tests', () {
    test('getRideTipStatus calls correct endpoint and parses response', () async {
      final mockApi = MockApiService();
      final repo = RideRepositoryImpl(apiService: mockApi);

      mockApi.nextResponse = ApiResponse.success({
        'rideId': 'ride_99',
        'hasTipped': false,
        'tipAmount': 0,
        'canTip': true,
      }, statusCode: 200);

      final resp = await repo.getRideTipStatus('ride_99');

      expect(resp.isSuccess, true);
      expect(mockApi.lastPath, contains('/api/rider/rides/ride_99/tip'));
      expect(resp.data?.rideId, 'ride_99');
      expect(resp.data?.canTip, true);
    });

    test('sendRideTip calls POST /api/rider/rides/:id/tip with payload', () async {
      final mockApi = MockApiService();
      final repo = RideRepositoryImpl(apiService: mockApi);

      mockApi.nextResponse = ApiResponse.success({
        'success': true,
        'message': '₹20 tip sent',
        'data': {
          'rideId': 'ride_101',
          'tipAmount': 20,
          'method': 'wallet',
        }
      }, statusCode: 200);

      final resp = await repo.sendRideTip(rideId: 'ride_101', amount: 20.0, method: 'wallet');

      expect(resp.isSuccess, true);
      expect(mockApi.lastPath, contains('/api/rider/rides/ride_101/tip'));
      expect(mockApi.lastData['amount'], 20.0);
      expect(mockApi.lastData['method'], 'wallet');
      expect(resp.data?.tipAmount, 20.0);
    });

    test('verifyRideTipPayment calls POST /api/rider/rides/:id/tip/verify', () async {
      final mockApi = MockApiService();
      final repo = RideRepositoryImpl(apiService: mockApi);

      mockApi.nextResponse = ApiResponse.success({
        'success': true,
        'message': '₹50 online tip verified!',
        'data': {
          'rideId': 'ride_202',
          'tipAmount': 50,
          'paymentId': 'pay_test_77',
        }
      }, statusCode: 200);

      final resp = await repo.verifyRideTipPayment(
        rideId: 'ride_202',
        orderId: 'order_test_88',
        paymentId: 'pay_test_77',
        signature: 'sig_test_99',
        amount: 50.0,
      );

      expect(resp.isSuccess, true);
      expect(mockApi.lastPath, contains('/api/rider/rides/ride_202/tip/verify'));
      expect(mockApi.lastData['razorpay_order_id'], 'order_test_88');
      expect(mockApi.lastData['razorpay_payment_id'], 'pay_test_77');
      expect(resp.data?.tipAmount, 50.0);
    });
  });

  group('TipNotifier Tests', () {
    test('enforces tip amount bounds (10 to 500)', () async {
      final mockApi = MockApiService();
      final repo = RideRepositoryImpl(apiService: mockApi);
      final container = ProviderContainer(
        overrides: [
          rideRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(tipProvider.notifier);

      // Too low (< 10)
      final lowResult = await notifier.payTipWithWallet(rideId: 'ride_1', amount: 5.0);
      expect(lowResult.isSuccess, false);
      expect(container.read(tipProvider).errorMessage, contains('between ₹10 and ₹500'));

      // Too high (> 500)
      final highResult = await notifier.payTipWithWallet(rideId: 'ride_1', amount: 600.0);
      expect(highResult.isSuccess, false);
      expect(container.read(tipProvider).errorMessage, contains('between ₹10 and ₹500'));
    });
  });

  group('TipCaptainBottomSheet Widget Tests', () {
    testWidgets('renders preset chips, wallet balance, and allows selection', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            walletProvider.overrideWith((ref) => WalletNotifierMock(
                  const WalletState(balance: 150.0, transactions: []),
                )),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: TipCaptainBottomSheet(
                rideId: 'ride_test_sheet',
                driverName: 'Rajesh Kumar',
                initialTip: 20.0,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify header
      expect(find.text('Tip Rajesh Kumar'), findsOneWidget);
      expect(find.text('100% of your tip goes directly to the captain.'), findsOneWidget);

      // Verify preset chips
      expect(find.text('₹10'), findsOneWidget);
      expect(find.text('₹20'), findsOneWidget);
      expect(find.text('₹50'), findsOneWidget);
      expect(find.text('₹100'), findsOneWidget);
      expect(find.text('Custom'), findsOneWidget);

      // Verify payment methods
      expect(find.text('Ridonova Wallet'), findsOneWidget);
      expect(find.text('UPI / Online Payment'), findsOneWidget);

      // Verify action button text
      expect(find.text('Pay ₹20 Tip to Captain'), findsOneWidget);

      // Select ₹50 chip
      await tester.tap(find.text('₹50'));
      await tester.pumpAndSettle();

      expect(find.text('Pay ₹50 Tip to Captain'), findsOneWidget);

      // Verify skip button
      expect(find.text('No Tip / Maybe Later'), findsOneWidget);
    });

    testWidgets('custom amount input allows typing custom tip', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            walletProvider.overrideWith((ref) => WalletNotifierMock(
                  const WalletState(balance: 500.0, transactions: []),
                )),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: TipCaptainBottomSheet(
                rideId: 'ride_test_custom',
                driverName: 'Vikram Singh',
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap Custom chip
      await tester.tap(find.text('Custom'));
      await tester.pumpAndSettle();

      expect(find.byType(TextFormField), findsOneWidget);

      // Enter 75
      await tester.enterText(find.byType(TextFormField), '75');
      await tester.pumpAndSettle();

      expect(find.text('Pay ₹75 Tip to Captain'), findsOneWidget);
    });
  });

  group('MyRidesTab Tip Button Widget Tests', () {
    testWidgets('shows Tip Captain button on untipped completed ride and Tipped badge on tipped ride', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final historyResponse = RideHistoryResponse(
        rides: [
          RideHistoryItemModel(
            id: 'ride_1',
            tripId: 'TRIP-101',
            vehicleType: 'cab',
            pickupAddress: 'Sector 18, Noida',
            dropAddress: 'Connaught Place',
            distance: 15.0,
            duration: '30 mins',
            paymentMethod: 'WALLET',
            fare: 280.0,
            driverName: 'Rajesh Kumar',
            driverPhone: '9876543210',
            vehicleNumber: 'DL 1Z AB 1234',
            rating: 4.8,
            status: 'completed',
            createdAt: '2026-11-15T10:00:00.000Z',
            tipAmount: 0.0, // Untipped
          ),
          RideHistoryItemModel(
            id: 'ride_2',
            tripId: 'TRIP-102',
            vehicleType: 'cab',
            pickupAddress: 'Saket',
            dropAddress: 'Gurugram',
            distance: 22.0,
            duration: '45 mins',
            paymentMethod: 'WALLET',
            fare: 450.0,
            driverName: 'Vikram Singh',
            driverPhone: '9876543211',
            vehicleNumber: 'HR 26 CD 5678',
            rating: 5.0,
            status: 'completed',
            createdAt: '2026-11-15T11:00:00.000Z',
            tipAmount: 50.0, // Already tipped
          ),
        ],
        totalRides: 2,
        currentPage: 1,
        totalPages: 1,
        limit: 10,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            rideHistoryProvider('complete').overrideWith((ref) => Future.value(historyResponse)),
            rideHistoryProvider('cancel').overrideWith((ref) => Future.value(RideHistoryResponse(
                  rides: [],
                  totalRides: 0,
                  currentPage: 1,
                  totalPages: 0,
                  limit: 10,
                ))),
          ],
          child: const MaterialApp(
            home: MyRidesTab(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Ride 1 (Untipped): Should show 'Tip Captain'
      expect(find.text('Tip Captain'), findsOneWidget);

      // Ride 2 (Tipped): Should show 'Tipped ₹50 ✓'
      expect(find.text('Tipped ₹50 ✓'), findsOneWidget);

      // Tapping 'Tip Captain' opens bottom sheet
      await tester.tap(find.text('Tip Captain'));
      await tester.pumpAndSettle();

      expect(find.text('Tip Rajesh Kumar'), findsOneWidget);
      expect(find.text('100% of your tip goes directly to the captain.'), findsOneWidget);
    });
  });
}

class WalletNotifierMock extends StateNotifier<WalletState> implements WalletNotifier {
  WalletNotifierMock(super.state);

  @override
  Future<void> loadWallet({bool showLoader = false}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
