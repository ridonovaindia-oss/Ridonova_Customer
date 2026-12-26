import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/api_service.dart';
import '../models/payment_models.dart';
import '../models/pending_ride_payment_model.dart';

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  final apiService = ref.watch(apiServiceProvider);
  return PaymentRepositoryImpl(apiService: apiService);
});

abstract class PaymentRepository {
  Future<ApiResponse<PendingRidePaymentModel?>> getPendingRidePayment();

  Future<ApiResponse<RazorpayOrderModel>> createRazorpayOrder({
    required double amount,
    String? rideId,
    String currency = 'INR',
    String purpose = 'ride_payment',
  });

  Future<ApiResponse<RazorpayVerifyResponse>> verifyRazorpayPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    String? rideId,
  });

  Future<ApiResponse<RazorpayOrderModel>> createWalletTopupOrder({
    required double amount,
    String currency = 'INR',
  });

  Future<ApiResponse<RazorpayVerifyResponse>> verifyWalletTopup({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  });

  Future<ApiResponse<WalletBalanceModel>> getWalletBalance();

  Future<ApiResponse<WalletTransactionsResponse>> getWalletTransactions({
    int page = 1,
    int limit = 20,
  });

  Future<ApiResponse<PaymentStatusModel>> getPaymentStatus(String orderId);

  Future<ApiResponse<PaymentHistoryResponse>> getPaymentHistory({
    int page = 1,
    int limit = 20,
  });

  Future<ApiResponse<RazorpayRefundResponse>> requestRefund({
    required String orderId,
    double? amount,
    String? reason,
  });

  Future<ApiResponse<Map<String, dynamic>>> payRideWithWallet({
    required String rideId,
    required double amount,
  });

  Future<ApiResponse<RazorpayOrderModel>> createCancellationDuesOrder({
    required double amount,
    String currency = 'INR',
  });

  Future<ApiResponse<RazorpayVerifyResponse>> verifyCancellationDuesPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  });

  Future<ApiResponse<Map<String, dynamic>>> payCancellationDuesWithWallet({
    double? amount,
  });
}

class PaymentRepositoryImpl implements PaymentRepository {
  final ApiService apiService;

  PaymentRepositoryImpl({required this.apiService});

  Map<String, dynamic> _unwrapDataMap(dynamic json) {
    if (json is Map) {
      final root = Map<String, dynamic>.from(json);
      if (root['data'] is Map) {
        return Map<String, dynamic>.from(root['data'] as Map);
      }
      return root;
    }
    return <String, dynamic>{};
  }

  String? _extractMessage(dynamic json) {
    if (json is Map && json['message'] != null) {
      return json['message'].toString();
    }
    return null;
  }

  Future<ApiResponse<T>> _handleParsedResponse<T>(
    Future<ApiResponse<dynamic>> requestFuture,
    T Function(dynamic json) parser,
  ) async {
    final res = await requestFuture;
    if (!res.isSuccess) {
      return ApiResponse.failure(
        res.message ?? 'Request failed. Please try again.',
        statusCode: res.statusCode,
        errors: res.errors,
      );
    }

    final raw = res.data;
    if (raw is Map && raw['success'] == false) {
      return ApiResponse.failure(
        _extractMessage(raw) ?? 'Operation failed. Please try again.',
        statusCode: res.statusCode,
      );
    }

    return ApiResponse.success(
      parser(raw),
      statusCode: res.statusCode,
      message: _extractMessage(raw) ?? res.message,
    );
  }

  @override
  Future<ApiResponse<PendingRidePaymentModel?>> getPendingRidePayment() {
    return apiService.get<PendingRidePaymentModel?>(
      ApiEndpoints.pendingRidePayment,
      fromJson: (json) {
        final data = json is Map ? json['data'] : null;
        return PendingRidePaymentModel.fromJson(data is Map ? data['pendingPayment'] : null);
      },
    );
  }

  @override
  Future<ApiResponse<RazorpayOrderModel>> createRazorpayOrder({
    required double amount,
    String? rideId,
    String currency = 'INR',
    String purpose = 'ride_payment',
  }) async {
    final body = <String, dynamic>{
      'amount': amount,
      'currency': currency,
      'purpose': purpose,
      if (rideId != null && rideId.trim().isNotEmpty) 'rideId': rideId.trim(),
    };

    return _handleParsedResponse<RazorpayOrderModel>(
      apiService.post<dynamic>(ApiEndpoints.razorpayCreateOrder, data: body),
      (json) => RazorpayOrderModel.fromJson(_unwrapDataMap(json)),
    );
  }

  @override
  Future<ApiResponse<RazorpayVerifyResponse>> verifyRazorpayPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    String? rideId,
  }) async {
    final body = <String, dynamic>{
      'razorpayOrderId': razorpayOrderId,
      'razorpayPaymentId': razorpayPaymentId,
      'razorpaySignature': razorpaySignature,
      if (rideId != null && rideId.trim().isNotEmpty) 'rideId': rideId.trim(),
    };

    return _handleParsedResponse<RazorpayVerifyResponse>(
      apiService.post<dynamic>(ApiEndpoints.razorpayVerify, data: body),
      (json) => RazorpayVerifyResponse.fromJson(
        _unwrapDataMap(json),
        rootMessage: _extractMessage(json),
      ),
    );
  }

  @override
  Future<ApiResponse<RazorpayOrderModel>> createWalletTopupOrder({
    required double amount,
    String currency = 'INR',
  }) async {
    final body = <String, dynamic>{'amount': amount, 'currency': currency};

    return _handleParsedResponse<RazorpayOrderModel>(
      apiService.post<dynamic>(
        ApiEndpoints.walletRazorpayCreateOrder,
        data: body,
      ),
      (json) => RazorpayOrderModel.fromJson(_unwrapDataMap(json)),
    );
  }

  @override
  Future<ApiResponse<RazorpayVerifyResponse>> verifyWalletTopup({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    final body = <String, dynamic>{
      'razorpayOrderId': razorpayOrderId,
      'razorpayPaymentId': razorpayPaymentId,
      'razorpaySignature': razorpaySignature,
    };

    return _handleParsedResponse<RazorpayVerifyResponse>(
      apiService.post<dynamic>(ApiEndpoints.walletRazorpayVerify, data: body),
      (json) => RazorpayVerifyResponse.fromJson(
        _unwrapDataMap(json),
        rootMessage: _extractMessage(json),
      ),
    );
  }

  @override
  Future<ApiResponse<WalletBalanceModel>> getWalletBalance() async {
    return _handleParsedResponse<WalletBalanceModel>(
      apiService.get<dynamic>(ApiEndpoints.walletBalance),
      (json) => WalletBalanceModel.fromJson(_unwrapDataMap(json)),
    );
  }

  @override
  Future<ApiResponse<WalletTransactionsResponse>> getWalletTransactions({
    int page = 1,
    int limit = 20,
  }) async {
    return _handleParsedResponse<WalletTransactionsResponse>(
      apiService.get<dynamic>(
        ApiEndpoints.walletTransactions,
        queryParameters: {'page': page, 'limit': limit},
      ),
      (json) => WalletTransactionsResponse.fromJson(json),
    );
  }

  @override
  Future<ApiResponse<PaymentStatusModel>> getPaymentStatus(
    String orderId,
  ) async {
    return _handleParsedResponse<PaymentStatusModel>(
      apiService.get<dynamic>(ApiEndpoints.razorpayStatus(orderId)),
      (json) => PaymentStatusModel.fromJson(_unwrapDataMap(json)),
    );
  }

  @override
  Future<ApiResponse<PaymentHistoryResponse>> getPaymentHistory({
    int page = 1,
    int limit = 20,
  }) async {
    return _handleParsedResponse<PaymentHistoryResponse>(
      apiService.get<dynamic>(
        ApiEndpoints.paymentHistory,
        queryParameters: {'page': page, 'limit': limit},
      ),
      (json) => PaymentHistoryResponse.fromJson(json),
    );
  }

  @override
  Future<ApiResponse<RazorpayRefundResponse>> requestRefund({
    required String orderId,
    double? amount,
    String? reason,
  }) async {
    final body = <String, dynamic>{
      'orderId': orderId,
      if (amount != null && amount > 0) 'amount': amount,
      if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
    };

    return _handleParsedResponse<RazorpayRefundResponse>(
      apiService.post<dynamic>(ApiEndpoints.razorpayRefund, data: body),
      (json) => RazorpayRefundResponse.fromJson(
        _unwrapDataMap(json),
        rootMessage: _extractMessage(json),
      ),
    );
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> payRideWithWallet({
    required String rideId,
    required double amount,
  }) async {
    final body = <String, dynamic>{
      'rideId': rideId,
      'amount': amount,
      'paymentMethod': 'wallet',
    };

    final res = await apiService.post<dynamic>(
      '/api/rider/rides/$rideId/payment',
      data: body,
    );

    if (res.isSuccess) {
      final raw = res.data;
      if (raw is Map && raw['success'] == false) {
        return ApiResponse.failure(
          _extractMessage(raw) ?? 'Wallet payment failed.',
          statusCode: res.statusCode,
          errors: raw['errors'],
        );
      }
      final unwrapped = _unwrapDataMap(raw);
      return ApiResponse.success(
        unwrapped,
        statusCode: res.statusCode,
        message: _extractMessage(raw) ?? res.message ?? 'Ride fare paid from wallet successfully.',
      );
    }

    // Only try alias route when primary route returned 404
    if (res.statusCode == 404) {
      final fallbackRes = await apiService.post<dynamic>(
        '/api/rider/payment/wallet',
        data: body,
      );

      if (fallbackRes.isSuccess) {
        final raw = fallbackRes.data;
        if (raw is Map && raw['success'] == false) {
          return ApiResponse.failure(
            _extractMessage(raw) ?? 'Wallet payment failed.',
            statusCode: fallbackRes.statusCode,
            errors: raw['errors'],
          );
        }
        final unwrapped = _unwrapDataMap(raw);
        return ApiResponse.success(
          unwrapped,
          statusCode: fallbackRes.statusCode,
          message: _extractMessage(raw) ?? fallbackRes.message ?? 'Ride fare paid from wallet successfully.',
        );
      }

      return ApiResponse.failure(
        fallbackRes.message ?? res.message ?? 'Wallet payment failed. Please try again.',
        statusCode: fallbackRes.statusCode ?? res.statusCode,
        errors: fallbackRes.errors ?? res.errors,
      );
    }

    return ApiResponse.failure(
      res.message ?? 'Wallet payment failed. Please check your balance.',
      statusCode: res.statusCode,
      errors: res.errors,
    );
  }

  @override
  Future<ApiResponse<RazorpayOrderModel>> createCancellationDuesOrder({
    required double amount,
    String currency = 'INR',
  }) async {
    final body = <String, dynamic>{
      'amount': amount,
      'currency': currency,
      'purpose': 'cancellation_dues',
    };
    return _handleParsedResponse<RazorpayOrderModel>(
      apiService.post<dynamic>(
        ApiEndpoints.walletDuesRazorpayCreateOrder,
        data: body,
      ),
      (json) => RazorpayOrderModel.fromJson(_unwrapDataMap(json)),
    );
  }

  @override
  Future<ApiResponse<RazorpayVerifyResponse>> verifyCancellationDuesPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    final body = <String, dynamic>{
      'razorpayOrderId': razorpayOrderId,
      'razorpayPaymentId': razorpayPaymentId,
      'razorpaySignature': razorpaySignature,
      'purpose': 'cancellation_dues',
    };
    return _handleParsedResponse<RazorpayVerifyResponse>(
      apiService.post<dynamic>(
        ApiEndpoints.walletDuesRazorpayVerify,
        data: body,
      ),
      (json) => RazorpayVerifyResponse.fromJson(
        _unwrapDataMap(json),
        rootMessage: _extractMessage(json),
      ),
    );
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> payCancellationDuesWithWallet({
    double? amount,
  }) async {
    final body = <String, dynamic>{
      if (amount != null && amount > 0) 'amount': amount,
    };
    return _handleParsedResponse<Map<String, dynamic>>(
      apiService.post<dynamic>(
        ApiEndpoints.walletDuesPayWithWallet,
        data: body,
      ),
      (json) => _unwrapDataMap(json),
    );
  }
}
