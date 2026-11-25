import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ridonova/core/constants/api_endpoints.dart';
import 'package:ridonova/core/network/api_response.dart';
import 'package:ridonova/core/network/api_service.dart';
import 'package:ridonova/features/home/data/models/payment_models.dart';
import 'package:ridonova/features/home/data/repositories/payment_repository.dart';

class _CapturedRequest {
  final String path;
  final ApiMethod method;
  final dynamic data;
  final Map<String, dynamic>? queryParameters;

  _CapturedRequest({
    required this.path,
    required this.method,
    this.data,
    this.queryParameters,
  });
}

class _FakeApiService extends ApiService {
  _CapturedRequest? lastRequest;
  dynamic nextResponse;

  _FakeApiService() : super(Dio());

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
    lastRequest = _CapturedRequest(
      path: path,
      method: method,
      data: data,
      queryParameters: queryParameters,
    );
    final parsed = (fromJson != null && nextResponse != null) ? fromJson(nextResponse) : nextResponse as T?;
    return ApiResponse.success(parsed, statusCode: 200);
  }
}

void main() {
  group('PaymentModels JSON parsing', () {
    test('parses upgraded RazorpayOrderModel with prefill', () {
      final order = RazorpayOrderModel.fromJson({
        'orderId': 'order_P1a2b3c4d5e6f7',
        'amount': 18050,
        'amountInRupees': 180.5,
        'currency': 'INR',
        'keyId': 'rzp_test_XXXXXXXXXXXX',
        'receipt': 'rcpt_rdr_123',
        'purpose': 'ride_payment',
        'actorRole': 'rider',
        'rideId': 'RIDE-123456',
        'status': 'created',
        'prefill': {
          'name': 'Rahul Sharma',
          'email': 'rider@ridonova.in',
          'contact': '+919876543210',
        },
      });

      expect(order.orderId, 'order_P1a2b3c4d5e6f7');
      expect(order.amount, 18050);
      expect(order.amountInRupees, 180.5);
      expect(order.keyId, 'rzp_test_XXXXXXXXXXXX');
      expect(order.purpose, 'ride_payment');
      expect(order.rideId, 'RIDE-123456');
      expect(order.prefill?.name, 'Rahul Sharma');
      expect(order.prefill?.email, 'rider@ridonova.in');
      expect(order.prefill?.contact, '+919876543210');
    });

    test('parses wallet top-up verify response', () {
      final res = RazorpayVerifyResponse.fromJson(
        {
          'alreadyProcessed': false,
          'orderId': 'order_wallet_1',
          'transactionId': 'pay_wallet_1',
          'paymentId': 'pay_wallet_1',
          'status': 'PAID',
          'purpose': 'wallet_topup',
          'actorRole': 'rider',
          'currency': 'INR',
          'amount': 500,
          'amountAdded': 500,
          'newBalance': 750,
        },
        rootMessage: 'Wallet top-up verified and ₹500.00 added successfully.',
      );

      expect(res.status, 'PAID');
      expect(res.purpose, 'wallet_topup');
      expect(res.amountAdded, 500.0);
      expect(res.newBalance, 750.0);
      expect(res.message, 'Wallet top-up verified and ₹500.00 added successfully.');
    });

    test('parses payment history and refund eligibility', () {
      final history = PaymentHistoryResponse.fromJson({
        'success': true,
        'data': {
          'payments': [
            {
              'orderId': 'order_1',
              'paymentId': 'pay_1',
              'amount': 180.5,
              'status': 'PAID',
              'purpose': 'ride_payment',
              'rideId': 'RIDE-123456',
              'createdAt': '2026-11-10T10:00:00Z',
            },
            {
              'orderId': 'order_2',
              'paymentId': 'pay_2',
              'amount': 500,
              'status': 'REFUNDED',
              'purpose': 'wallet_topup',
              'refundId': 'rfnd_1',
              'refundStatus': 'processed',
            },
          ],
          'pagination': {'currentPage': 1, 'totalPages': 2, 'total': 25, 'limit': 20},
        },
      });

      expect(history.payments.length, 2);
      expect(history.payments[0].canRequestRefund, isTrue);
      expect(history.payments[1].isRefunded, isTrue);
      expect(history.payments[1].canRequestRefund, isFalse);
      expect(history.totalPages, 2);
      expect(history.totalCount, 25);
    });
  });

  group('PaymentRepositoryImpl endpoints and payloads', () {
    late _FakeApiService fakeApi;
    late PaymentRepositoryImpl repo;

    setUp(() {
      fakeApi = _FakeApiService();
      repo = PaymentRepositoryImpl(apiService: fakeApi);
    });

    test('createRazorpayOrder sends purpose=ride_payment and rideId', () async {
      fakeApi.nextResponse = {
        'success': true,
        'data': {'orderId': 'order_1', 'amount': 18050, 'currency': 'INR', 'keyId': 'rzp_test_XXXXXXXXXXXX'},
      };

      final res = await repo.createRazorpayOrder(amount: 180.50, rideId: 'RIDE-123456');
      expect(res.isSuccess, isTrue);
      expect(fakeApi.lastRequest?.path, ApiEndpoints.razorpayCreateOrder);
      expect(fakeApi.lastRequest?.method, ApiMethod.post);
      expect(fakeApi.lastRequest?.data, {
        'amount': 180.50,
        'currency': 'INR',
        'purpose': 'ride_payment',
        'rideId': 'RIDE-123456',
      });
    });

    test('createWalletTopupOrder and verifyWalletTopup hit wallet endpoints', () async {
      fakeApi.nextResponse = {
        'success': true,
        'data': {'orderId': 'order_w1', 'amount': 50000, 'currency': 'INR', 'keyId': 'rzp_test_XXXXXXXXXXXX'},
      };
      await repo.createWalletTopupOrder(amount: 500);
      expect(fakeApi.lastRequest?.path, ApiEndpoints.walletRazorpayCreateOrder);
      expect(fakeApi.lastRequest?.data, {'amount': 500.0, 'currency': 'INR'});

      fakeApi.nextResponse = {
        'success': true,
        'message': 'Wallet top-up verified',
        'data': {'orderId': 'order_w1', 'transactionId': 'pay_w1', 'status': 'PAID', 'newBalance': 500},
      };
      final verifyRes = await repo.verifyWalletTopup(
        razorpayOrderId: 'order_w1',
        razorpayPaymentId: 'pay_w1',
        razorpaySignature: 'sig_w1',
      );
      expect(fakeApi.lastRequest?.path, ApiEndpoints.walletRazorpayVerify);
      expect(verifyRes.data?.newBalance, 500.0);
    });

    test('wallet balance, transactions, status, history, and refund endpoints', () async {
      fakeApi.nextResponse = {'success': true, 'data': {'balance': 500, 'currency': 'INR'}};
      final bal = await repo.getWalletBalance();
      expect(fakeApi.lastRequest?.path, ApiEndpoints.walletBalance);
      expect(bal.data?.balance, 500.0);

      fakeApi.nextResponse = {
        'success': true,
        'data': {
          'transactions': [
            {'id': 'tx1', 'type': 'credit', 'amount': 500, 'description': 'Top-up', 'status': 'PAID', 'createdAt': '2026-11-10T10:00:00Z'}
          ],
        },
      };
      final tx = await repo.getWalletTransactions(page: 1, limit: 20);
      expect(fakeApi.lastRequest?.path, ApiEndpoints.walletTransactions);
      expect(tx.data?.transactions.length, 1);
      expect(tx.data?.transactions.first.isCredit, isTrue);

      fakeApi.nextResponse = {
        'success': true,
        'data': {'orderId': 'order_1', 'status': 'PAID', 'amount': 180.5},
      };
      final st = await repo.getPaymentStatus('order_1');
      expect(fakeApi.lastRequest?.path, '/api/rider/payment/razorpay/status/order_1');
      expect(st.data?.status, 'PAID');

      fakeApi.nextResponse = {'success': true, 'data': {'payments': []}};
      await repo.getPaymentHistory(page: 2, limit: 20);
      expect(fakeApi.lastRequest?.path, ApiEndpoints.paymentHistory);
      expect(fakeApi.lastRequest?.queryParameters, {'page': 2, 'limit': 20});

      fakeApi.nextResponse = {
        'success': true,
        'data': {
          'refundId': 'rfnd_1',
          'paymentId': 'pay_1',
          'orderId': 'order_1',
          'amount': 180.5,
          'currency': 'INR',
          'status': 'processed',
          'reason': 'Ride cancelled',
        },
      };
      final refRes = await repo.requestRefund(orderId: 'order_1', amount: 180.5, reason: 'Ride cancelled');
      expect(fakeApi.lastRequest?.path, ApiEndpoints.razorpayRefund);
      expect(refRes.data?.refundId, 'rfnd_1');
      expect(refRes.data?.status, 'processed');
    });

    test('treats HTTP 200 success=false payload as failure with backend message', () async {
      fakeApi.nextResponse = {
        'success': false,
        'message': 'Invalid Razorpay signature',
      };

      final res = await repo.verifyRazorpayPayment(
        razorpayOrderId: 'order_1',
        razorpayPaymentId: 'pay_1',
        razorpaySignature: 'bad_sig',
        rideId: 'RIDE-1',
      );
      expect(res.isSuccess, isFalse);
      expect(res.message, 'Invalid Razorpay signature');
    });

    test('converts paise amount when amountInPaise matches amount on status', () async {
      fakeApi.nextResponse = {
        'success': true,
        'data': {'orderId': 'order_2', 'status': 'PAID', 'amount': 18050, 'amountInPaise': 18050},
      };

      final st = await repo.getPaymentStatus('order_2');
      expect(st.isSuccess, isTrue);
      expect(st.data?.amount, 180.5);
    });

    test('payRideWithWallet successfully posts rideId and amount', () async {
      fakeApi.nextResponse = {
        'success': true,
        'message': 'Ride fare paid from wallet successfully.',
        'data': {'status': 'PAID', 'rideId': 'RIDE-WAL-77', 'amount': 150.0},
      };

      final res = await repo.payRideWithWallet(rideId: 'RIDE-WAL-77', amount: 150.0);
      expect(res.isSuccess, isTrue);
      expect(fakeApi.lastRequest?.path, '/api/rider/rides/RIDE-WAL-77/payment');
      expect(res.data?['status'], 'PAID');
    });
  });
}

