import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/payment_models.dart';
import '../data/repositories/payment_repository.dart';

class PaymentHistoryState {
  final bool isLoading;
  final bool isLoadingMore;
  final bool isCheckingStatus;
  final bool isRefunding;
  final List<PaymentHistoryItemModel> payments;
  final int currentPage;
  final int totalPages;
  final PaymentStatusModel? checkedStatus;
  final RazorpayRefundResponse? lastRefund;
  final String? errorMessage;

  const PaymentHistoryState({
    this.isLoading = false,
    this.isLoadingMore = false,
    this.isCheckingStatus = false,
    this.isRefunding = false,
    this.payments = const [],
    this.currentPage = 1,
    this.totalPages = 1,
    this.checkedStatus,
    this.lastRefund,
    this.errorMessage,
  });

  bool get hasMore => currentPage < totalPages;

  PaymentHistoryState copyWith({
    bool? isLoading,
    bool? isLoadingMore,
    bool? isCheckingStatus,
    bool? isRefunding,
    List<PaymentHistoryItemModel>? payments,
    int? currentPage,
    int? totalPages,
    PaymentStatusModel? checkedStatus,
    bool clearCheckedStatus = false,
    RazorpayRefundResponse? lastRefund,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PaymentHistoryState(
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isCheckingStatus: isCheckingStatus ?? this.isCheckingStatus,
      isRefunding: isRefunding ?? this.isRefunding,
      payments: payments ?? this.payments,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
      checkedStatus: clearCheckedStatus ? null : (checkedStatus ?? this.checkedStatus),
      lastRefund: lastRefund ?? this.lastRefund,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class PaymentHistoryNotifier extends StateNotifier<PaymentHistoryState> {
  final PaymentRepository _repository;

  PaymentHistoryNotifier(this._repository) : super(const PaymentHistoryState());

  Future<void> loadHistory({bool showLoader = true}) async {
    if (showLoader) {
      state = state.copyWith(isLoading: true, clearError: true);
    }

    final res = await _repository.getPaymentHistory(page: 1, limit: 20);
    if (res.isSuccess && res.data != null) {
      state = state.copyWith(
        isLoading: false,
        payments: res.data!.payments,
        currentPage: res.data!.currentPage,
        totalPages: res.data!.totalPages,
        clearError: true,
      );
    } else {
      state = state.copyWith(
        isLoading: false,
        errorMessage: res.message ?? 'Failed to load payment history.',
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore) return;

    state = state.copyWith(isLoadingMore: true);
    final nextPage = state.currentPage + 1;
    final res = await _repository.getPaymentHistory(page: nextPage, limit: 20);

    if (res.isSuccess && res.data != null) {
      state = state.copyWith(
        isLoadingMore: false,
        payments: [...state.payments, ...res.data!.payments],
        currentPage: res.data!.currentPage,
        totalPages: res.data!.totalPages,
      );
    } else {
      state = state.copyWith(
        isLoadingMore: false,
        errorMessage: res.message ?? 'Could not load more payments.',
      );
    }
  }

  Future<PaymentStatusModel?> checkOrderStatus(String orderId) async {
    if (orderId.trim().isEmpty) return null;
    state = state.copyWith(isCheckingStatus: true, clearCheckedStatus: true, clearError: true);

    final res = await _repository.getPaymentStatus(orderId.trim());
    if (res.isSuccess && res.data != null) {
      state = state.copyWith(isCheckingStatus: false, checkedStatus: res.data);
      return res.data;
    } else {
      state = state.copyWith(
        isCheckingStatus: false,
        errorMessage: res.message ?? 'Failed to fetch payment status.',
      );
      return null;
    }
  }

  Future<RazorpayRefundResponse?> submitRefund({
    required String orderId,
    double? amount,
    String? reason,
  }) async {
    state = state.copyWith(isRefunding: true, clearError: true);

    final res = await _repository.requestRefund(
      orderId: orderId,
      amount: amount,
      reason: reason,
    );

    if (res.isSuccess && res.data != null) {
      state = state.copyWith(isRefunding: false, lastRefund: res.data);
      // Refresh history to reflect updated refund status
      await loadHistory(showLoader: false);
      return res.data;
    } else {
      state = state.copyWith(
        isRefunding: false,
        errorMessage: res.message ?? 'Refund request failed.',
      );
      return null;
    }
  }
}

final paymentHistoryProvider = StateNotifierProvider<PaymentHistoryNotifier, PaymentHistoryState>((ref) {
  final repository = ref.watch(paymentRepositoryProvider);
  return PaymentHistoryNotifier(repository);
});

