import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../../../../core/network/api_response.dart';
import '../data/models/payment_models.dart';
import '../data/repositories/payment_repository.dart';
import 'ride_invoice_provider.dart';
import 'ride_provider.dart';
import 'wallet_provider.dart';

enum PaymentFlowPurpose { ridePayment, walletTopup, cancellationDues }

class PaymentState {
  final bool isProcessing;
  final bool isSuccess;
  final PaymentFlowPurpose purpose;
  final String? activeOrderId;
  final String? transactionId;
  final String? successMessage;
  final String? errorMessage;
  final String? currentRideId;
  final double? walletNewBalance;
  final double? amountAdded;
  final RazorpayVerifyResponse? lastVerification;

  const PaymentState({
    this.isProcessing = false,
    this.isSuccess = false,
    this.purpose = PaymentFlowPurpose.ridePayment,
    this.activeOrderId,
    this.transactionId,
    this.successMessage,
    this.errorMessage,
    this.currentRideId,
    this.walletNewBalance,
    this.amountAdded,
    this.lastVerification,
  });

  PaymentState copyWith({
    bool? isProcessing,
    bool? isSuccess,
    PaymentFlowPurpose? purpose,
    String? activeOrderId,
    String? transactionId,
    String? successMessage,
    String? errorMessage,
    String? currentRideId,
    double? walletNewBalance,
    double? amountAdded,
    RazorpayVerifyResponse? lastVerification,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return PaymentState(
      isProcessing: isProcessing ?? this.isProcessing,
      isSuccess: isSuccess ?? this.isSuccess,
      purpose: purpose ?? this.purpose,
      activeOrderId: activeOrderId ?? this.activeOrderId,
      transactionId: transactionId ?? this.transactionId,
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      currentRideId: currentRideId ?? this.currentRideId,
      walletNewBalance: clearSuccess ? null : (walletNewBalance ?? this.walletNewBalance),
      amountAdded: clearSuccess ? null : (amountAdded ?? this.amountAdded),
      lastVerification: clearSuccess ? null : (lastVerification ?? this.lastVerification),
    );
  }
}

class PaymentNotifier extends StateNotifier<PaymentState> {
  final PaymentRepository _paymentRepository;
  final Ref _ref;
  late final Razorpay _razorpay;

  PaymentNotifier(this._paymentRepository, this._ref) : super(const PaymentState()) {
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
    state = const PaymentState();
  }

  /// Start Razorpay Ride Fare Payment flow:
  /// 1. Create order on backend (`POST /api/rider/payment/razorpay/create-order`)
  /// 2. Open Razorpay Checkout Sheet
  Future<bool> initiateRazorpayPayment({
    required double amount,
    String? rideId,
    String userName = '',
    String userPhone = '',
    String userEmail = '',
  }) async {
    return _startOrderAndCheckout(
      purpose: PaymentFlowPurpose.ridePayment,
      rideId: rideId,
      description: 'Ride Fare Payment',
      userName: userName,
      userPhone: userPhone,
      userEmail: userEmail,
      createOrderCall: () => _paymentRepository.createRazorpayOrder(
        amount: amount,
        rideId: rideId,
        purpose: 'ride_payment',
      ),
    );
  }

  /// Start Razorpay Wallet Top-Up flow:
  /// 1. Create order on backend (`POST /api/rider/wallet/razorpay/create-order`)
  /// 2. Open Razorpay Checkout Sheet
  Future<bool> initiateWalletTopup({
    required double amount,
    String userName = '',
    String userPhone = '',
    String userEmail = '',
  }) async {
    return _startOrderAndCheckout(
      purpose: PaymentFlowPurpose.walletTopup,
      rideId: null,
      description: 'Ridonova Wallet Top-Up',
      userName: userName,
      userPhone: userPhone,
      userEmail: userEmail,
      createOrderCall: () => _paymentRepository.createWalletTopupOrder(amount: amount),
    );
  }

  /// Start Razorpay Pending Cancellation Dues Payment flow:
  /// 1. Create order on backend (`POST /api/rider/wallet/dues/create-order`)
  /// 2. Open Razorpay Checkout Sheet
  Future<bool> initiateCancellationDuesPayment({
    required double amount,
    String userName = '',
    String userPhone = '',
    String userEmail = '',
  }) async {
    return _startOrderAndCheckout(
      purpose: PaymentFlowPurpose.cancellationDues,
      rideId: null,
      description: 'Pending Cancellation Dues',
      userName: userName,
      userPhone: userPhone,
      userEmail: userEmail,
      createOrderCall: () => _paymentRepository.createCancellationDuesOrder(amount: amount),
    );
  }

  /// Pay pending cancellation dues directly using customer's Ridonova Wallet balance
  Future<bool> payCancellationDuesWithWallet({double? amount}) async {
    state = state.copyWith(
      isProcessing: true,
      isSuccess: false,
      purpose: PaymentFlowPurpose.cancellationDues,
      clearError: true,
      clearSuccess: true,
    );

    final response = await _paymentRepository.payCancellationDuesWithWallet(amount: amount);

    if (response.isSuccess) {
      final rawNewBal = response.data?['newBalance'] ?? response.data?['walletBalance'];
      final rawRemaining = response.data?['remainingPendingDues'];
      final parsedNewBal = rawNewBal is num ? rawNewBal.toDouble() : double.tryParse(rawNewBal?.toString() ?? '');
      final parsedRem = rawRemaining is num ? rawRemaining.toDouble() : double.tryParse(rawRemaining?.toString() ?? '');

      final walletNotifier = _ref.read(walletProvider.notifier);
      if (parsedNewBal != null) walletNotifier.updateBalance(parsedNewBal);
      if (parsedRem != null) walletNotifier.updatePendingDues(parsedRem);
      await walletNotifier.loadWallet(showLoader: false);

      state = state.copyWith(
        isProcessing: false,
        isSuccess: true,
        walletNewBalance: parsedNewBal,
        successMessage: response.message ?? 'Pending cancellation dues paid from wallet!',
      );
      return true;
    } else {
      state = state.copyWith(
        isProcessing: false,
        isSuccess: false,
        errorMessage: response.message ?? 'Could not pay cancellation dues from wallet.',
      );
      return false;
    }
  }

  /// Pay ride fare directly using customer's wallet balance
  Future<bool> payRideWithWallet({
    required String rideId,
    required double amount,
  }) async {
    state = state.copyWith(
      isProcessing: true,
      isSuccess: false,
      purpose: PaymentFlowPurpose.ridePayment,
      currentRideId: rideId,
      clearError: true,
      clearSuccess: true,
    );

    final response = await _paymentRepository.payRideWithWallet(
      rideId: rideId,
      amount: amount,
    );

    if (response.isSuccess) {
      final rawNewBalance =
          response.data?['newBalance'] ?? response.data?['riderWalletBalance'];
      final parsedNewBalance = rawNewBalance is num
          ? rawNewBalance.toDouble()
          : double.tryParse(rawNewBalance?.toString() ?? '');

      final walletNotifier = _ref.read(walletProvider.notifier);
      if (parsedNewBalance != null) {
        walletNotifier.updateBalance(parsedNewBalance);
      }
      await walletNotifier.loadWallet(showLoader: false);
      _ref.invalidate(rideInvoiceProvider(rideId));
      _ref.invalidate(rideHistoryProvider('complete'));

      state = state.copyWith(
        isProcessing: false,
        isSuccess: true,
        walletNewBalance: parsedNewBalance,
        transactionId:
            response.data?['transactionId']?.toString() ??
            'WAL_${DateTime.now().millisecondsSinceEpoch}',
        successMessage:
            response.message ?? 'Ride fare paid from wallet successfully!',
      );
      return true;
    } else {
      state = state.copyWith(
        isProcessing: false,
        isSuccess: false,
        errorMessage: response.message ?? 'Wallet payment failed. Please check your balance.',
      );
      return false;
    }
  }

  Future<bool> _startOrderAndCheckout({
    required PaymentFlowPurpose purpose,
    required String? rideId,
    required String description,
    required String userName,
    required String userPhone,
    required String userEmail,
    required Future<ApiResponse<RazorpayOrderModel>> Function() createOrderCall,
  }) async {
    state = state.copyWith(
      isProcessing: true,
      isSuccess: false,
      purpose: purpose,
      currentRideId: rideId,
      clearError: true,
      clearSuccess: true,
    );

    final response = await createOrderCall();

    if (!response.isSuccess && response.errors is Map && response.errors['code'] == 'RIDE_ALREADY_PAID') {
      state = state.copyWith(isProcessing: false, isSuccess: true, successMessage: response.message);
      return true;
    }
    if (!response.isSuccess || response.data == null) {
      state = state.copyWith(
        isProcessing: false,
        errorMessage: response.message ?? 'Failed to create payment order. Please try again.',
      );
      return false;
    }

    final order = response.data!;
    if (order.orderId.isEmpty || order.amount <= 0) {
      state = state.copyWith(
        isProcessing: false,
        errorMessage: 'Invalid order details received from payment server.',
      );
      return false;
    }

    final resolvedKey = order.keyId.isNotEmpty ? order.keyId : PaymentConstants.fallbackRazorpayKeyId;
    final prefillName = (order.prefill?.name.isNotEmpty ?? false) ? order.prefill!.name : userName;
    final prefillContact = (order.prefill?.contact.isNotEmpty ?? false) ? order.prefill!.contact : userPhone;
    final prefillEmail = (order.prefill?.email.isNotEmpty ?? false) ? order.prefill!.email : userEmail;

    final options = <String, dynamic>{
      'key': resolvedKey,
      'amount': order.amount,
      'currency': order.currency.isNotEmpty ? order.currency : 'INR',
      'name': 'Ridonova Rides',
      'order_id': order.orderId,
      'description': description,
      'timeout': 300,
      'prefill': <String, String>{
        if (prefillName.isNotEmpty) 'name': prefillName,
        if (prefillContact.isNotEmpty) 'contact': prefillContact,
        if (prefillEmail.isNotEmpty) 'email': prefillEmail,
      },
      'theme': <String, String>{
        'color': '#F27F0F',
      },
    };

    state = state.copyWith(activeOrderId: order.orderId);

    try {
      _razorpay.open(options);
      return true;
    } catch (e) {
      state = state.copyWith(
        isProcessing: false,
        errorMessage: 'Could not open Razorpay checkout: $e',
      );
      return false;
    }
  }

  Future<void> _handlePaymentSuccess(PaymentSuccessResponse response) async {
    final orderId = (response.orderId != null && response.orderId!.isNotEmpty)
        ? response.orderId!
        : (state.activeOrderId ?? '');
    final paymentId = response.paymentId ?? '';
    final signature = response.signature ?? '';

    if (orderId.isEmpty || paymentId.isEmpty || signature.isEmpty) {
      state = state.copyWith(
        isProcessing: false,
        isSuccess: false,
        errorMessage: 'Incomplete payment confirmation received. Please check payment status.',
      );
      return;
    }

    final verifyRes = state.purpose == PaymentFlowPurpose.walletTopup
        ? await _paymentRepository.verifyWalletTopup(
            razorpayOrderId: orderId,
            razorpayPaymentId: paymentId,
            razorpaySignature: signature,
          )
        : state.purpose == PaymentFlowPurpose.cancellationDues
            ? await _paymentRepository.verifyCancellationDuesPayment(
                razorpayOrderId: orderId,
                razorpayPaymentId: paymentId,
                razorpaySignature: signature,
              )
            : await _paymentRepository.verifyRazorpayPayment(
                razorpayOrderId: orderId,
                razorpayPaymentId: paymentId,
                razorpaySignature: signature,
                rideId: state.currentRideId,
              );

    if (verifyRes.isSuccess && verifyRes.data != null) {
      final data = verifyRes.data!;
      if (state.purpose == PaymentFlowPurpose.walletTopup) {
        final walletNotifier = _ref.read(walletProvider.notifier);
        walletNotifier.applyTopupBalance(data.newBalance);
        await walletNotifier.loadWallet(showLoader: false);
      } else if (state.purpose == PaymentFlowPurpose.cancellationDues) {
        final walletNotifier = _ref.read(walletProvider.notifier);
        walletNotifier.updatePendingDues(0.0);
        await walletNotifier.loadWallet(showLoader: false);
      } else {
        // Ride payment online may also settle carried-over dues -> refresh wallet silently
        await _ref.read(walletProvider.notifier).loadWallet(showLoader: false);
      }

      state = state.copyWith(
        isProcessing: false,
        isSuccess: true,
        transactionId: data.transactionId.isNotEmpty ? data.transactionId : paymentId,
        successMessage: data.message ?? 'Payment verified successfully!',
        walletNewBalance: data.newBalance,
        amountAdded: data.amountAdded,
        lastVerification: data,
      );
    } else {
      state = state.copyWith(
        isProcessing: false,
        isSuccess: false,
        errorMessage: verifyRes.message ?? 'Payment verification failed.',
      );
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    state = state.copyWith(
      isProcessing: false,
      isSuccess: false,
      errorMessage: response.message ?? 'Payment failed or cancelled by user.',
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    state = state.copyWith(
      isProcessing: false,
      errorMessage: 'External wallet selected: ${response.walletName ?? 'Unknown'}',
    );
  }
}

final paymentProvider = StateNotifierProvider<PaymentNotifier, PaymentState>((ref) {
  final repository = ref.watch(paymentRepositoryProvider);
  return PaymentNotifier(repository, ref);
});
