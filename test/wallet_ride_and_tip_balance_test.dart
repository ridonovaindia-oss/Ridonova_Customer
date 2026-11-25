import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ridonova/core/network/api_response.dart';
import 'package:ridonova/core/services/socket_service.dart';
import 'package:ridonova/features/home/data/models/payment_models.dart';
import 'package:ridonova/features/home/data/models/tip_model.dart';
import 'package:ridonova/features/home/data/repositories/payment_repository.dart';
import 'package:ridonova/features/home/data/repositories/ride_repository.dart';
import 'package:ridonova/features/home/providers/payment_provider.dart';
import 'package:ridonova/features/home/providers/tip_provider.dart';
import 'package:ridonova/features/home/providers/wallet_provider.dart';

class InMemoryWalletBackend {
  double balance = 1000.0;
  final List<WalletTransactionModel> transactions = [
    const WalletTransactionModel(
      id: 'TXN-TOPUP-1',
      type: 'credit',
      amount: 1000.0,
      balanceAfter: 1000.0,
      description: 'Wallet Top-Up via Razorpay',
      status: 'COMPLETED',
      createdAt: '2026-11-18T10:00:00.000Z',
    ),
  ];

  double debit(double amount, String description, String id) {
    balance = ((balance - amount) * 100).round() / 100.0;
    transactions.insert(
      0,
      WalletTransactionModel(
        id: id,
        type: 'debit',
        amount: amount,
        balanceAfter: balance,
        description: description,
        status: 'COMPLETED',
        createdAt: DateTime.now().toIso8601String(),
      ),
    );
    return balance;
  }
}

class FakePaymentRepository implements PaymentRepository {
  final InMemoryWalletBackend backend;
  FakePaymentRepository(this.backend);

  @override
  Future<ApiResponse<WalletBalanceModel>> getWalletBalance() async {
    return ApiResponse.success(
      WalletBalanceModel(balance: backend.balance, currency: 'INR'),
    );
  }

  @override
  Future<ApiResponse<WalletTransactionsResponse>> getWalletTransactions({
    int page = 1,
    int limit = 20,
  }) async {
    return ApiResponse.success(
      WalletTransactionsResponse(
        transactions: List.from(backend.transactions),
        currentPage: 1,
        totalPages: 1,
        totalCount: backend.transactions.length,
        balance: backend.balance,
      ),
    );
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> payRideWithWallet({
    required String rideId,
    required double amount,
  }) async {
    if (backend.balance < amount) {
      return ApiResponse.failure(
        'Insufficient wallet balance',
        statusCode: 400,
      );
    }
    final newBal = backend.debit(
      amount,
      'Ride Fare Paid ($rideId)',
      'TXN-RIDE-PAY-$rideId',
    );
    return ApiResponse.success({
      'rideId': rideId,
      'amount': amount,
      'paymentMethod': 'wallet',
      'status': 'PAID',
      'transactionId': 'TXN-RIDE-PAY-$rideId',
      'newBalance': newBal,
      'riderWalletBalance': newBal,
    }, message: '₹${amount.toStringAsFixed(2)} ride fare paid from wallet!');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeRideRepoForTip implements RideRepository {
  final InMemoryWalletBackend backend;
  FakeRideRepoForTip(this.backend);

  @override
  Future<ApiResponse<SendTipResult>> sendRideTip({
    required String rideId,
    required double amount,
    required String method,
  }) async {
    if (method == 'wallet') {
      if (backend.balance < amount) {
        return ApiResponse.failure(
          'Insufficient wallet balance',
          statusCode: 400,
        );
      }
      final newBal = backend.debit(
        amount,
        'Tip to Captain for Ride $rideId',
        'TXN-TIP-$rideId',
      );
      return ApiResponse.success(
        SendTipResult(
          isSuccess: true,
          tipAmount: amount,
          method: 'wallet',
          newWalletBalance: newBal,
          driverName: 'Usama',
        ),
        message: '₹${amount.toInt()} tip sent to Captain!',
      );
    }
    return ApiResponse.failure('Unsupported method');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeWalletSocketService extends SocketService {
  final _walletCtrl = StreamController<Map<String, dynamic>>.broadcast();

  @override
  Stream<Map<String, dynamic>> get walletUpdates => _walletCtrl.stream;

  void emitWalletUpdate(Map<String, dynamic> data) => _walletCtrl.add(data);

  @override
  void disconnect() {}

  @override
  void dispose() {
    _walletCtrl.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    const channel = MethodChannel('razorpay_flutter');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
          return null;
        });
  });

  group('Rider Wallet Balance Update (Ride Fare + Captain Tip)', () {
    test(
      'WalletTransactionModel normalizes negative debit amounts to positive abs()',
      () {
        final tx = WalletTransactionModel.fromJson({
          'id': 'tx-neg-1',
          'type': 'debit',
          'amount': -10,
          'balanceAfter': 990,
          'title': 'Tip to Captain',
          'createdAt': '2026-11-18T16:50:28.630Z',
        });
        expect(tx.isCredit, isFalse);
        expect(tx.amount, equals(10.0));
        expect(tx.balanceAfter, equals(990.0));
      },
    );

    test(
      'Paying ride fare AND tipping captain from wallet updates balance accurately',
      () async {
        final backend = InMemoryWalletBackend();
        final fakePaymentRepo = FakePaymentRepository(backend);
        final fakeRideRepo = FakeRideRepoForTip(backend);
        final fakeSocket = FakeWalletSocketService();

        final container = ProviderContainer(
          overrides: [
            paymentRepositoryProvider.overrideWithValue(fakePaymentRepo),
            rideRepositoryProvider.overrideWithValue(fakeRideRepo),
            socketServiceProvider.overrideWithValue(fakeSocket),
          ],
        );
        addTearDown(container.dispose);

        // 1. Load initial wallet (₹1000)
        await container.read(walletProvider.notifier).loadWallet();
        expect(container.read(walletProvider).balance, equals(1000.0));

        // 2. Pay Ride Fare (₹148.60) from Wallet
        final paid = await container
            .read(paymentProvider.notifier)
            .payRideWithWallet(rideId: 'RDN-561697', amount: 148.60);
        expect(paid, isTrue);
        expect(container.read(walletProvider).balance, equals(851.40));
        expect(
          container.read(paymentProvider).walletNewBalance,
          equals(851.40),
        );

        // 3. Pay Tip (₹10) from Wallet on same ride
        final tipRes = await container
            .read(tipProvider.notifier)
            .payTipWithWallet(rideId: 'RDN-561697', amount: 10.0);
        expect(tipRes.isSuccess, isTrue);
        expect(container.read(walletProvider).balance, equals(841.40));

        // 4. Verify ledger contains top-up + ride payment + tip (3 entries, exact balances)
        final txns = container.read(walletProvider).transactions;
        expect(txns.length, equals(3));
        expect(txns[0].description, contains('Tip'));
        expect(txns[0].amount, equals(10.0));
        expect(txns[0].balanceAfter, equals(841.40));
        expect(txns[1].description, contains('Ride Fare Paid'));
        expect(txns[1].amount, equals(148.60));
        expect(txns[1].balanceAfter, equals(851.40));
      },
    );

    test(
      'Real-time socket rider_wallet_updated event updates walletProvider balance immediately',
      () async {
        final backend = InMemoryWalletBackend();
        final fakePaymentRepo = FakePaymentRepository(backend);
        final fakeSocket = FakeWalletSocketService();

        final container = ProviderContainer(
          overrides: [
            paymentRepositoryProvider.overrideWithValue(fakePaymentRepo),
            socketServiceProvider.overrideWithValue(fakeSocket),
          ],
        );
        addTearDown(container.dispose);

        await container.read(walletProvider.notifier).loadWallet();
        expect(container.read(walletProvider).balance, equals(1000.0));

        fakeSocket.emitWalletUpdate({
          'userId': 'rider-1',
          'balance': 750.50,
          'amountDebited': 249.50,
          'reason': 'ride_payment',
        });

        await Future.delayed(const Duration(milliseconds: 30));
        expect(container.read(walletProvider).balance, equals(750.50));
      },
    );
  });
}
