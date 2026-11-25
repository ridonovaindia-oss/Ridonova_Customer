import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../data/models/payment_models.dart';
import '../data/models/tip_model.dart';
import '../data/repositories/ride_repository.dart';
import 'ride_invoice_provider.dart';
import 'ride_provider.dart';
import 'wallet_provider.dart';

class TipState {
  final bool isProcessing;
  final bool isSuccess;
  final String? activeRideId;
  final double? tipAmount;
  final String? method; // 'wallet' or 'online'
  final String? successMessage;
  final String? errorMessage;
  final bool needsTopUp;
  final double? currentWalletBalance;
  final double? requiredWalletAmount;
  final String? activeOrderId;
  final Map<String, RideTipStatusModel> tipStatuses;

  const TipState({
    this.isProcessing = false,
    this.isSuccess = false,
    this.activeRideId,
    this.tipAmount,
    this.method,
    this.successMessage,
    this.errorMessage,
    this.needsTopUp = false,
    this.currentWalletBalance,
    this.requiredWalletAmount,
    this.activeOrderId,
    this.tipStatuses = const {},
  });

  TipState copyWith({
    bool? isProcessing,
    bool? isSuccess,
    String? activeRideId,
    double? tipAmount,
    String? method,
    String? successMessage,
    String? errorMessage,
    bool? needsTopUp,
    double? currentWalletBalance,
    double? requiredWalletAmount,
    String? activeOrderId,
    Map<String, RideTipStatusModel>? tipStatuses,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return TipState(
      isProcessing: isProcessing ?? this.isProcessing,
      isSuccess: isSuccess ?? this.isSuccess,
      activeRideId: activeRideId ?? this.activeRideId,
      tipAmount: tipAmount ?? this.tipAmount,
      method: method ?? this.method,
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      needsTopUp: needsTopUp ?? this.needsTopUp,
      currentWalletBalance: currentWalletBalance ?? this.currentWalletBalance,
      requiredWalletAmount: requiredWalletAmount ?? this.requiredWalletAmount,
      activeOrderId: activeOrderId ?? this.activeOrderId,
      tipStatuses: tipStatuses ?? this.tipStatuses,
    );
  }
}

/// Family provider to easily query tipping status for any ride
final rideTipStatusProvider = FutureProvider.family<RideTipStatusModel, String>((ref, rideId) async {
  final repo = ref.watch(rideRepositoryProvider);
  final response = await repo.getRideTipStatus(rideId);
  if (response.isSuccess && response.data != null) {
    return response.data!;
  }
  return RideTipStatusModel(rideId: rideId);
});

class TipNotifier extends StateNotifier<TipState> {
  final RideRepository _rideRepository;
  final Ref _ref;
  late final Razorpay _razorpay;

  TipNotifier(this._rideRepository, this._ref) : super(const TipState()) {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  void resetState() {
    state = state.copyWith(
      isProcessing: false,
      isSuccess: false,
      clearError: true,
      clearSuccess: true,
      needsTopUp: false,
    );
  }

  /// Fetch and cache tip status for a completed ride
  Future<RideTipStatusModel?> fetchTipStatus(String rideId) async {
    final response = await _rideRepository.getRideTipStatus(rideId);
    if (response.isSuccess && response.data != null) {
      final updated = Map<String, RideTipStatusModel>.from(state.tipStatuses);
      updated[rideId] = response.data!;
      state = state.copyWith(tipStatuses: updated);
      return response.data;
    }
    return null;
  }

  /// Pay optional tip directly using Ridonova Wallet balance
  Future<SendTipResult> payTipWithWallet({
    required String rideId,
    required double amount,
  }) async {
    if (amount < 10 || amount > 500) {
      const err = 'Tip amount must be between ₹10 and ₹500.';
      state = state.copyWith(isProcessing: false, errorMessage: err);
      return const SendTipResult(isSuccess: false, errorMessage: err);
    }

    state = state.copyWith(
      isProcessing: true,
      isSuccess: false,
      activeRideId: rideId,
      tipAmount: amount,
      method: 'wallet',
      clearError: true,
      clearSuccess: true,
      needsTopUp: false,
    );

    final response = await _rideRepository.sendRideTip(
      rideId: rideId,
      amount: amount,
      method: 'wallet',
    );

    if (response.isSuccess && response.data != null) {
      final result = response.data!;

      // Immediately reflect deducted balance in wallet state, then sync full ledger
      final walletNotifier = _ref.read(walletProvider.notifier);
      if (result.newWalletBalance != null) {
        walletNotifier.updateBalance(result.newWalletBalance);
      }
      await walletNotifier.loadWallet(showLoader: false);
      _ref.invalidate(rideInvoiceProvider(rideId));
      _ref.invalidate(rideTipStatusProvider(rideId));
      _ref.invalidate(rideHistoryProvider('complete'));

      final updatedStatuses = Map<String, RideTipStatusModel>.from(state.tipStatuses);
      updatedStatuses[rideId] = RideTipStatusModel(
        rideId: rideId,
        hasTipped: true,
        tipAmount: amount,
        method: 'wallet',
        canTip: false,
      );

      state = state.copyWith(
        isProcessing: false,
        isSuccess: true,
        successMessage: response.message ?? '₹${amount.toInt()} tip sent to Captain successfully!',
        tipStatuses: updatedStatuses,
      );

      return result;
    } else {
      final errors = response.errors is Map ? (response.errors as Map) : {};
      final result = response.data ??
          SendTipResult(
            isSuccess: false,
            tipAmount: amount,
            method: 'wallet',
            message: response.message,
            errorMessage: response.message,
            needsTopUp: errors['needsTopUp'] == true,
            currentWalletBalance: (errors['currentBalance'] as num?)?.toDouble(),
            requiredWalletAmount: (errors['requiredAmount'] as num?)?.toDouble(),
          );

      state = state.copyWith(
        isProcessing: false,
        isSuccess: false,
        errorMessage: result.errorMessage ?? response.message ?? 'Failed to send tip from wallet.',
        needsTopUp: result.needsTopUp,
        currentWalletBalance: result.currentWalletBalance,
        requiredWalletAmount: result.requiredWalletAmount,
      );

      return result;
    }
  }

  /// Initiate online Razorpay tip checkout
  Future<SendTipResult> payTipWithOnline({
    required String rideId,
    required double amount,
    String userName = '',
    String userPhone = '',
    String userEmail = '',
  }) async {
    if (amount < 10 || amount > 500) {
      const err = 'Tip amount must be between ₹10 and ₹500.';
      state = state.copyWith(isProcessing: false, errorMessage: err);
      return const SendTipResult(isSuccess: false, errorMessage: err);
    }

    state = state.copyWith(
      isProcessing: true,
      isSuccess: false,
      activeRideId: rideId,
      tipAmount: amount,
      method: 'online',
      clearError: true,
      clearSuccess: true,
      needsTopUp: false,
    );

    final response = await _rideRepository.sendRideTip(
      rideId: rideId,
      amount: amount,
      method: 'online',
    );

    if (response.isSuccess && response.data != null) {
      final order = response.data!;

      if (order.requiresPayment && order.orderId != null && order.orderId!.isNotEmpty) {
        state = state.copyWith(activeOrderId: order.orderId);

        final resolvedKey = order.keyId != null && order.keyId!.isNotEmpty
            ? order.keyId!
            : PaymentConstants.fallbackRazorpayKeyId;

        final options = <String, dynamic>{
          'key': resolvedKey,
          'amount': (amount * 100).toInt(),
          'currency': order.currency?.isNotEmpty == true ? order.currency! : 'INR',
          'name': 'Ridonova Rides',
          'order_id': order.orderId,
          'description': 'Captain Tip (${order.driverName ?? "Captain"})',
          'timeout': 300,
          'prefill': <String, String>{
            if (userName.isNotEmpty) 'name': userName,
            if (userPhone.isNotEmpty) 'contact': userPhone,
            if (userEmail.isNotEmpty) 'email': userEmail,
          },
          'theme': <String, String>{
            'color': '#F27F0F',
          },
        };

        try {
          _razorpay.open(options);
        } catch (e) {
          state = state.copyWith(
            isProcessing: false,
            errorMessage: 'Could not open Razorpay checkout: $e',
          );
        }

        return order;
      } else {
        // Direct success without checkout
        _ref.invalidate(rideInvoiceProvider(rideId));
        _ref.invalidate(rideTipStatusProvider(rideId));
        _ref.invalidate(rideHistoryProvider('complete'));

        state = state.copyWith(
          isProcessing: false,
          isSuccess: true,
          successMessage: response.message ?? '₹${amount.toInt()} tip credited to Captain!',
        );
        return order;
      }
    } else {
      state = state.copyWith(
        isProcessing: false,
        isSuccess: false,
        errorMessage: response.message ?? 'Failed to initiate tip payment.',
      );
      return response.data ?? const SendTipResult(isSuccess: false);
    }
  }

  Future<void> _handlePaymentSuccess(PaymentSuccessResponse response) async {
    final rideId = state.activeRideId ?? '';
    final orderId = response.orderId ?? state.activeOrderId ?? '';
    final paymentId = response.paymentId ?? '';
    final signature = response.signature ?? '';
    final amount = state.tipAmount ?? 0.0;

    if (rideId.isEmpty || orderId.isEmpty || paymentId.isEmpty) {
      state = state.copyWith(
        isProcessing: false,
        isSuccess: false,
        errorMessage: 'Payment confirmation incomplete. Please contact support if debited.',
      );
      return;
    }

    final verifyResp = await _rideRepository.verifyRideTipPayment(
      rideId: rideId,
      orderId: orderId,
      paymentId: paymentId,
      signature: signature,
      amount: amount,
    );

    if (verifyResp.isSuccess) {
      _ref.invalidate(rideInvoiceProvider(rideId));
      _ref.invalidate(rideTipStatusProvider(rideId));
      _ref.invalidate(rideHistoryProvider('complete'));

      final updatedStatuses = Map<String, RideTipStatusModel>.from(state.tipStatuses);
      updatedStatuses[rideId] = RideTipStatusModel(
        rideId: rideId,
        hasTipped: true,
        tipAmount: amount,
        method: 'online',
        canTip: false,
      );

      state = state.copyWith(
        isProcessing: false,
        isSuccess: true,
        successMessage: verifyResp.message ?? '₹${amount.toInt()} online tip verified and credited to Captain! 🎉',
        tipStatuses: updatedStatuses,
      );
    } else {
      state = state.copyWith(
        isProcessing: false,
        isSuccess: false,
        errorMessage: verifyResp.message ?? 'Could not verify tip payment. Please contact support.',
      );
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    state = state.copyWith(
      isProcessing: false,
      isSuccess: false,
      errorMessage: response.message ?? 'Tip payment was cancelled or failed.',
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    state = state.copyWith(
      isProcessing: false,
      isSuccess: false,
      errorMessage: 'External wallet ${response.walletName ?? ""} selected. Please complete payment.',
    );
  }
}

final tipProvider = StateNotifierProvider<TipNotifier, TipState>((ref) {
  final repo = ref.watch(rideRepositoryProvider);
  return TipNotifier(repo, ref);
});
