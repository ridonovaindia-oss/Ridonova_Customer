import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ridonova/core/network/api_response.dart';
import 'package:ridonova/core/theme/app_theme.dart';
import 'package:ridonova/features/auth/data/models/auth_models.dart';
import 'package:ridonova/features/auth/providers/auth_provider.dart';
import 'package:ridonova/features/home/data/models/payment_models.dart';
import 'package:ridonova/features/home/data/models/pending_ride_payment_model.dart';
import 'package:ridonova/features/home/data/models/ride_models.dart';
import 'package:ridonova/features/home/data/repositories/payment_repository.dart';
import 'package:ridonova/features/home/presentation/payment_history_screen.dart';
import 'package:ridonova/features/home/presentation/payment_methods_screen.dart';
import 'package:ridonova/features/home/presentation/tabs/profile_tab.dart';
import 'package:ridonova/features/home/presentation/wallet_screen.dart';
import 'package:ridonova/features/home/presentation/widgets/trip_completion_payment_dialog.dart';
import 'package:ridonova/features/home/providers/payment_provider.dart';
import 'package:ridonova/features/home/providers/ride_provider.dart';

class _FakePaymentRepository implements PaymentRepository {
  bool shouldFail = false;

  @override
  Future<ApiResponse<PendingRidePaymentModel?>> getPendingRidePayment() async => ApiResponse.success(null);

  @override
  Future<ApiResponse<RazorpayOrderModel>> createRazorpayOrder({
    required double amount,
    String? rideId,
    String currency = 'INR',
    String purpose = 'ride_payment',
  }) async {
    return ApiResponse.success(
      const RazorpayOrderModel(
        orderId: 'order_test_1',
        amount: 1000,
        amountInRupees: 10,
        currency: 'INR',
        keyId: 'rzp_test_XXXXXXXXXXXX',
      ),
    );
  }

  @override
  Future<ApiResponse<RazorpayVerifyResponse>> verifyRazorpayPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    String? rideId,
  }) async {
    return ApiResponse.success(
      const RazorpayVerifyResponse(transactionId: 'pay_test_1', status: 'PAID'),
    );
  }

  @override
  Future<ApiResponse<RazorpayOrderModel>> createWalletTopupOrder({
    required double amount,
    String currency = 'INR',
  }) async {
    return ApiResponse.success(
      const RazorpayOrderModel(
        orderId: 'order_wallet_1',
        amount: 50000,
        amountInRupees: 500,
        currency: 'INR',
        keyId: 'rzp_test_XXXXXXXXXXXX',
      ),
    );
  }

  @override
  Future<ApiResponse<RazorpayVerifyResponse>> verifyWalletTopup({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    return ApiResponse.success(
      const RazorpayVerifyResponse(
        transactionId: 'pay_wallet_1',
        status: 'PAID',
        amountAdded: 500,
        newBalance: 1000,
      ),
    );
  }

  @override
  Future<ApiResponse<WalletBalanceModel>> getWalletBalance() async {
    if (shouldFail) return ApiResponse.failure('Wallet load failed');
    return ApiResponse.success(
      const WalletBalanceModel(balance: 500.0, currency: 'INR'),
    );
  }

  @override
  Future<ApiResponse<WalletTransactionsResponse>> getWalletTransactions({
    int page = 1,
    int limit = 20,
  }) async {
    if (shouldFail) return ApiResponse.failure('Transactions load failed');
    return ApiResponse.success(
      const WalletTransactionsResponse(
        transactions: [
          WalletTransactionModel(
            id: 'tx_1',
            type: 'credit',
            amount: 500,
            description: 'Wallet Top-Up',
            paymentId: 'pay_wallet_1',
            balanceAfter: 500,
            status: 'PAID',
            createdAt: '2026-11-10T10:00:00Z',
          ),
        ],
      ),
    );
  }

  @override
  Future<ApiResponse<PaymentStatusModel>> getPaymentStatus(
    String orderId,
  ) async {
    return ApiResponse.success(
      PaymentStatusModel(orderId: orderId, status: 'PAID', amount: 180.5),
    );
  }

  @override
  Future<ApiResponse<PaymentHistoryResponse>> getPaymentHistory({
    int page = 1,
    int limit = 20,
  }) async {
    if (shouldFail) return ApiResponse.failure('History load failed');
    return ApiResponse.success(
      const PaymentHistoryResponse(
        payments: [
          PaymentHistoryItemModel(
            id: 'hist_1',
            orderId: 'order_P1a2b3',
            paymentId: 'pay_P1a2b3',
            transactionId: 'pay_P1a2b3',
            amount: 180.5,
            status: 'PAID',
            purpose: 'ride_payment',
            paymentMethod: 'razorpay',
            rideId: 'RIDE-123456',
            createdAt: '2026-11-10T10:00:00Z',
          ),
        ],
      ),
    );
  }

  @override
  Future<ApiResponse<RazorpayRefundResponse>> requestRefund({
    required String orderId,
    double? amount,
    String? reason,
  }) async {
    return ApiResponse.success(
      RazorpayRefundResponse(
        refundId: 'rfnd_1',
        paymentId: 'pay_P1a2b3',
        orderId: orderId,
        amount: amount ?? 180.5,
        status: 'processed',
        reason: reason,
      ),
    );
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> payRideWithWallet({
    required String rideId,
    required double amount,
  }) async {
    if (shouldFail) return ApiResponse.failure('Wallet payment failed');
    return ApiResponse.success({
      'status': 'PAID',
      'rideId': rideId,
      'amount': amount,
      'transactionId': 'tx_wallet_ride_1',
    }, message: 'Ride fare paid from wallet successfully.');
  }

  @override
  Future<ApiResponse<RazorpayOrderModel>> createCancellationDuesOrder({
    required double amount,
    String currency = 'INR',
  }) async {
    return ApiResponse.success(
      RazorpayOrderModel(
        orderId: 'order_dues_1',
        amount: (amount * 100).round(),
        amountInRupees: amount,
        currency: currency,
        keyId: 'rzp_test_XXXXXXXXXXXX',
        purpose: 'cancellation_dues',
      ),
    );
  }

  @override
  Future<ApiResponse<RazorpayVerifyResponse>> verifyCancellationDuesPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    return ApiResponse.success(
      const RazorpayVerifyResponse(
        transactionId: 'pay_dues_1',
        status: 'PAID',
        purpose: 'cancellation_dues',
      ),
    );
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> payCancellationDuesWithWallet({
    double? amount,
  }) async {
    if (shouldFail) return ApiResponse.failure('Dues payment failed');
    return ApiResponse.success({
      'settledAmount': amount ?? 29.0,
      'remainingPendingDues': 0.0,
      'newBalance': 471.0,
    }, message: 'Pending cancellation dues paid from wallet.');
  }
}

class _StubAuthNotifier extends StateNotifier<AuthState>
    implements AuthNotifier {
  _StubAuthNotifier()
    : super(
        AuthState(
          isAuthenticated: true,
          user: UserModel(
            id: 'u1',
            fullName: 'Rahul Sharma',
            phone: '9876543210',
            email: 'rider@ridonova.in',
          ),
        ),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubPaymentNotifier extends StateNotifier<PaymentState>
    implements PaymentNotifier {
  _StubPaymentNotifier() : super(const PaymentState());

  @override
  Future<bool> initiateRazorpayPayment({
    required double amount,
    String? rideId,
    String userName = '',
    String userPhone = '',
    String userEmail = '',
  }) async => true;

  @override
  Future<bool> initiateWalletTopup({
    required double amount,
    String userName = '',
    String userPhone = '',
    String userEmail = '',
  }) async => true;

  @override
  Future<bool> payRideWithWallet({
    required String rideId,
    required double amount,
  }) async {
    state = state.copyWith(
      isSuccess: true,
      purpose: PaymentFlowPurpose.ridePayment,
      currentRideId: rideId,
      transactionId: 'tx_wallet_test_1',
    );
    return true;
  }

  @override
  Future<bool> initiateCancellationDuesPayment({
    required double amount,
    String userName = '',
    String userPhone = '',
    String userEmail = '',
  }) async => true;

  @override
  Future<bool> payCancellationDuesWithWallet({double? amount}) async {
    state = state.copyWith(
      isSuccess: true,
      purpose: PaymentFlowPurpose.cancellationDues,
      successMessage: 'Pending cancellation dues paid from wallet!',
    );
    return true;
  }

  @override
  void resetState() => state = const PaymentState();
}

class _StubRideNotifier extends StateNotifier<RideState>
    implements RideNotifier {
  _StubRideNotifier() : super(const RideState());

  @override
  void setPaymentMethod(String method) {
    state = state.copyWith(selectedPaymentMethod: method);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestApp extends StatelessWidget {
  final Widget child;
  final _FakePaymentRepository repo;

  const _TestApp({required this.child, required this.repo});

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        paymentRepositoryProvider.overrideWithValue(repo),
        authProvider.overrideWith((ref) => _StubAuthNotifier()),
        paymentProvider.overrideWith((ref) => _StubPaymentNotifier()),
        rideProvider.overrideWith((ref) => _StubRideNotifier()),
      ],
      child: MaterialApp(theme: AppTheme.lightTheme, home: child),
    );
  }
}

void main() {
  testWidgets(
    'PaymentMethodsScreen renders without RenderBox layout errors under AppTheme',
    (tester) async {
      final repo = _FakePaymentRepository();

      await tester.pumpWidget(
        _TestApp(repo: repo, child: const PaymentMethodsScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Payments & Wallet'), findsOneWidget);
      expect(
        find.text('Ridonova Wallet'),
        findsNWidgets(2),
      ); // Summary header + payment selector card
      expect(find.text('₹500.00'), findsOneWidget);
      expect(find.text('Add Money'), findsOneWidget);
      expect(find.text('UPI / Online (Razorpay)'), findsOneWidget);

      // No test payment button: it would charge customers real money on live keys
      expect(find.textContaining('Test Razorpay'), findsNothing);

      // Verify Cash and Payment History options are removed from this screen as requested
      expect(find.text('Cash'), findsNothing);
      expect(find.text('Payment History & Refunds'), findsNothing);
    },
  );

  testWidgets(
    'WalletScreen renders balance, add money, transactions, and error retry cleanly',
    (tester) async {
      final repo = _FakePaymentRepository();

      await tester.pumpWidget(
        _TestApp(repo: repo, child: const WalletScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ridonova Wallet'), findsOneWidget);
      expect(find.text('₹500.00'), findsOneWidget);
      expect(find.text('Add Money via Razorpay'), findsOneWidget);
      expect(find.text('Wallet Top-Up'), findsOneWidget);
    },
  );

  testWidgets('WalletScreen renders error retry state cleanly', (tester) async {
    final failingRepo = _FakePaymentRepository()..shouldFail = true;
    await tester.pumpWidget(
      _TestApp(repo: failingRepo, child: const WalletScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('PaymentHistoryScreen renders error retry state cleanly', (
    tester,
  ) async {
    final failingRepo = _FakePaymentRepository()..shouldFail = true;
    await tester.pumpWidget(
      _TestApp(repo: failingRepo, child: const PaymentHistoryScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Try Again'), findsOneWidget);
  });

  testWidgets(
    'PaymentHistoryScreen renders list, detail sheet, refund dialog, and error retry cleanly',
    (tester) async {
      final repo = _FakePaymentRepository();

      await tester.pumpWidget(
        _TestApp(repo: repo, child: const PaymentHistoryScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Payment History'), findsOneWidget);
      expect(find.text('Ride Fare Payment'), findsOneWidget);
      expect(find.text('₹180.50'), findsOneWidget);

      // Open detail bottom sheet
      await tester.tap(find.text('Ride Fare Payment'));
      await tester.pumpAndSettle();

      expect(find.text('Check Status'), findsOneWidget);
      expect(find.text('Request Refund'), findsOneWidget);

      // Tap Check Status
      await tester.tap(find.text('Check Status'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Live Razorpay Status: PAID'), findsOneWidget);

      // Tap Request Refund -> opens _RefundDialog
      await tester.tap(find.text('Request Refund'));
      await tester.pumpAndSettle();
      expect(find.text('Submit Refund'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'ProfileTab renders section-wise cards, live wallet balance, and dialogs cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = _FakePaymentRepository();

      await tester.pumpWidget(_TestApp(repo: repo, child: const ProfileTab()));
      await tester.pumpAndSettle();

      // 1. Verify User Header & Rating
      expect(find.text('Rahul Sharma'), findsOneWidget);
      expect(find.text('+91 9876543210'), findsOneWidget);
      expect(find.text('Rider Rating'), findsOneWidget);

      // 2. Verify all 4 Section Headers
      expect(find.text('PAYMENTS & FINANCES'), findsOneWidget);
      expect(find.text('RIDES & PLACES'), findsOneWidget);
      expect(find.text('REWARDS & UPDATES'), findsOneWidget);
      expect(find.text('ACCOUNT & SUPPORT'), findsOneWidget);

      // 3. Section 1 items & live wallet balance
      expect(find.text('Ridonova Wallet'), findsOneWidget);
      expect(find.text('₹500.00'), findsOneWidget);
      expect(find.text('Payments & Online Setup'), findsOneWidget);
      expect(find.text('Payment History & Refunds'), findsOneWidget);
      expect(find.text('Spending Summary'), findsOneWidget);

      // 4. Section 2 items
      expect(find.text('Saved Places'), findsOneWidget);
      expect(find.text('Favorite Captains'), findsOneWidget);
      expect(find.text('Safety Toolkit'), findsOneWidget);

      // 5. Section 3 items
      expect(find.text('Refer & Earn'), findsOneWidget);
      expect(find.text('₹100 OFF'), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);

      // 6. Section 4 items
      expect(find.text('Edit Profile Details'), findsOneWidget);
      expect(find.text('Help & 24/7 Support'), findsOneWidget);
      expect(find.text('Settings & Account Deletion'), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);

      // 7. Verify Log Out Dialog renders without RenderBox errors
      await tester.ensureVisible(find.text('Log out'));
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.text(
          'Are you sure you want to log out? All active processes and timers will be stopped.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);

      // 8. Verify Settings & Account Deletion modal + dialog
      await tester.ensureVisible(find.text('Settings & Account Deletion'));
      await tester.tap(find.text('Settings & Account Deletion'));
      await tester.pumpAndSettle();

      expect(find.text('Delete Account'), findsOneWidget);
      await tester.tap(find.text('Delete Account'));
      await tester.pumpAndSettle();

      expect(find.text('Delete Permanently'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'TripCompletionPaymentDialog opens and dismisses cleanly without Navigator popping assertion errors',
    (tester) async {
      final repo = _FakePaymentRepository();
      final testRide = RideModel(
        rideId: 'RIDE-123456',
        status: RideStatus.completed,
        pickupAddress: 'Sector 62',
        pickupLat: 28.5355,
        pickupLng: 77.3910,
        dropAddress: 'Connaught Place',
        dropLat: 28.6315,
        dropLng: 77.2167,
        rideType: RideType.cab,
        fare: 180.5,
      );

      bool? result;

      await tester.pumpWidget(
        _TestApp(
          repo: repo,
          child: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await TripCompletionPaymentDialog.show(
                  context,
                  testRide,
                );
              },
              child: const Text('Open Completion Dialog'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap to open
      await tester.tap(find.text('Open Completion Dialog'));
      await tester.pumpAndSettle();

      expect(find.text('Trip Completed! 🎉'), findsOneWidget);
      expect(find.text('Total Ride Fare'), findsOneWidget);
      expect(find.text('₹181'), findsOneWidget);

      // Tap Pay Cash & Rate Captain button
      await tester.tap(find.textContaining('Rate Captain'));
      await tester.pumpAndSettle();

      expect(find.text('Trip Completed! 🎉'), findsNothing);
      expect(result, isTrue);
    },
  );

  testWidgets(
    'TripCompletionPaymentDialog displays Ridonova Wallet with balance and allows paying via wallet',
    (tester) async {
      final repo = _FakePaymentRepository();
      final testRide = RideModel(
        rideId: 'RIDE-WAL-123',
        status: RideStatus.completed,
        pickupAddress: 'Noida City Center',
        pickupLat: 28.5747,
        pickupLng: 77.3560,
        dropAddress: 'Botanical Garden',
        dropLat: 28.5644,
        dropLng: 77.3344,
        rideType: RideType.auto,
        fare: 120.0,
      );

      bool? result;

      await tester.pumpWidget(
        _TestApp(
          repo: repo,
          child: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await TripCompletionPaymentDialog.show(
                  context,
                  testRide,
                );
              },
              child: const Text('Open Wallet Completion Dialog'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Wallet Completion Dialog'));
      await tester.pumpAndSettle();

      // Verify Wallet Option is displayed
      expect(find.text('Ridonova Wallet'), findsOneWidget);
      expect(find.text('Sufficient'), findsOneWidget);
      expect(find.textContaining('Balance: ₹500.00'), findsOneWidget);

      // Select Wallet mode
      await tester.tap(find.text('Ridonova Wallet'));
      await tester.pumpAndSettle();

      // Verify Action button reflects wallet payment
      expect(find.text('Pay ₹120 via Wallet & Rate Captain'), findsOneWidget);

      // Tap Pay via Wallet button
      await tester.tap(find.text('Pay ₹120 via Wallet & Rate Captain'));
      await tester.pumpAndSettle();

      expect(find.text('Trip Completed! 🎉'), findsNothing);
      expect(result, isTrue);
    },
  );

  test('RideState.payableEstimate respects a coupon that covers the full fare', () {
    expect(const RideState(estimatedFare: 120, appliedDiscount: 120).payableEstimate, 0);
    expect(const RideState(estimatedFare: 120, appliedDiscount: 80).payableEstimate, 40);
    expect(const RideState(estimatedFare: 120, appliedDiscount: 200).payableEstimate, 0);
    expect(const RideState(estimatedFare: 120).payableEstimate, 120);
  });

  testWidgets('TripCompletionPaymentDialog asks for no payment when a coupon covered the full fare', (tester) async {
    final testRide = RideModel(
      rideId: 'RIDE-COUPON-0',
      status: RideStatus.completed,
      pickupAddress: 'A',
      pickupLat: 20.29,
      pickupLng: 85.82,
      dropAddress: 'B',
      dropLat: 20.30,
      dropLng: 85.83,
      rideType: RideType.cab,
      fare: 0,
    );
    bool? result;

    await tester.pumpWidget(
      _TestApp(
        repo: _FakePaymentRepository(),
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              result = await TripCompletionPaymentDialog.show(context, testRide);
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Your coupon covered the full fare'), findsOneWidget);
    expect(find.text('Choose Payment Option:'), findsNothing);
    expect(find.text('Ridonova Wallet'), findsNothing);

    await tester.tap(find.text('Continue & Rate Captain'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });
}
