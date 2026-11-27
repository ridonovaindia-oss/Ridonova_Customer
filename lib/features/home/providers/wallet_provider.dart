import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/socket_service.dart';
import '../data/models/payment_models.dart';
import '../data/repositories/payment_repository.dart';

class WalletState {
  final bool isLoading;
  final bool isLoadingMore;
  final double balance;
  final double pendingDues;
  final List<PendingDueItemModel> pendingDuesItems;
  final String currency;
  final List<WalletTransactionModel> transactions;
  final int currentPage;
  final int totalPages;
  final String? errorMessage;

  const WalletState({
    this.isLoading = false,
    this.isLoadingMore = false,
    this.balance = 0.0,
    this.pendingDues = 0.0,
    this.pendingDuesItems = const [],
    this.currency = 'INR',
    this.transactions = const [],
    this.currentPage = 1,
    this.totalPages = 1,
    this.errorMessage,
  });

  bool get hasMore => currentPage < totalPages;
  bool get hasPendingDues => pendingDues > 0;
  bool get canPayDuesWithWallet => pendingDues > 0 && balance >= pendingDues;

  WalletState copyWith({
    bool? isLoading,
    bool? isLoadingMore,
    double? balance,
    double? pendingDues,
    List<PendingDueItemModel>? pendingDuesItems,
    String? currency,
    List<WalletTransactionModel>? transactions,
    int? currentPage,
    int? totalPages,
    String? errorMessage,
    bool clearError = false,
  }) {
    return WalletState(
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      balance: balance ?? this.balance,
      pendingDues: pendingDues ?? this.pendingDues,
      pendingDuesItems: pendingDuesItems ?? this.pendingDuesItems,
      currency: currency ?? this.currency,
      transactions: transactions ?? this.transactions,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class WalletNotifier extends StateNotifier<WalletState> {
  final PaymentRepository _repository;
  StreamSubscription<Map<String, dynamic>>? _walletSocketSub;

  WalletNotifier(this._repository, [SocketService? socketService])
      : super(const WalletState()) {
    if (socketService != null) {
      _walletSocketSub = socketService.walletUpdates.listen((data) {
        final rawBalance = data['balance'] ?? data['newBalance'] ?? data['riderWalletBalance'];
        final parsed = rawBalance is num
            ? rawBalance.toDouble()
            : double.tryParse(rawBalance?.toString() ?? '');
        final rawDues = data['pendingDues'] ?? data['remainingPendingDues'];
        final parsedDues = rawDues is num
            ? rawDues.toDouble()
            : double.tryParse(rawDues?.toString() ?? '');
        if ((parsed != null || parsedDues != null) && mounted) {
          state = state.copyWith(
            balance: parsed ?? state.balance,
            pendingDues: parsedDues ?? state.pendingDues,
            pendingDuesItems: parsedDues != null && parsedDues <= 0
                ? const []
                : state.pendingDuesItems,
            clearError: true,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _walletSocketSub?.cancel();
    super.dispose();
  }

  Future<void> loadWallet({bool showLoader = true}) async {
    if (showLoader) {
      state = state.copyWith(isLoading: true, clearError: true);
    }

    final balanceFuture = _repository.getWalletBalance();
    final txFuture = _repository.getWalletTransactions(page: 1, limit: 20);
    final balanceRes = await balanceFuture;
    final txRes = await txFuture;

    double resolvedBalance = state.balance;
    double resolvedPendingDues = state.pendingDues;
    List<PendingDueItemModel> resolvedDuesItems = state.pendingDuesItems;
    String resolvedCurrency = state.currency;
    List<WalletTransactionModel> resolvedTx = state.transactions;
    int currentPage = 1;
    int totalPages = 1;
    String? errorMsg;

    if (balanceRes.isSuccess && balanceRes.data != null) {
      resolvedBalance = balanceRes.data!.balance;
      resolvedPendingDues = balanceRes.data!.pendingDues;
      resolvedDuesItems = balanceRes.data!.pendingDuesItems;
      resolvedCurrency = balanceRes.data!.currency;
    } else {
      errorMsg = balanceRes.message;
    }

    if (txRes.isSuccess && txRes.data != null) {
      resolvedTx = txRes.data!.transactions;
      currentPage = txRes.data!.currentPage;
      totalPages = txRes.data!.totalPages;
      if (!balanceRes.isSuccess && txRes.data!.balance != null) {
        resolvedBalance = txRes.data!.balance!;
        errorMsg = null;
      }
    } else {
      errorMsg ??= txRes.message;
    }

    state = state.copyWith(
      isLoading: false,
      balance: resolvedBalance,
      pendingDues: resolvedPendingDues,
      pendingDuesItems: resolvedDuesItems,
      currency: resolvedCurrency,
      transactions: resolvedTx,
      currentPage: currentPage,
      totalPages: totalPages,
      errorMessage: errorMsg,
      clearError: errorMsg == null,
    );
  }

  Future<void> loadMoreTransactions() async {
    if (state.isLoadingMore || !state.hasMore) return;

    state = state.copyWith(isLoadingMore: true);
    final nextPage = state.currentPage + 1;
    final res = await _repository.getWalletTransactions(page: nextPage, limit: 20);

    if (res.isSuccess && res.data != null) {
      state = state.copyWith(
        isLoadingMore: false,
        transactions: [...state.transactions, ...res.data!.transactions],
        currentPage: res.data!.currentPage,
        totalPages: res.data!.totalPages,
      );
    } else {
      state = state.copyWith(
        isLoadingMore: false,
        errorMessage: res.message ?? 'Could not load more transactions.',
      );
    }
  }

  void updateBalance(double? newBalance) {
    if (newBalance != null && mounted) {
      state = state.copyWith(balance: newBalance, clearError: true);
    }
  }

  void applyTopupBalance(double? newBalance) {
    updateBalance(newBalance);
  }

  void updatePendingDues(double? pendingDues) {
    if (pendingDues != null && mounted) {
      state = state.copyWith(
        pendingDues: pendingDues,
        pendingDuesItems: pendingDues <= 0 ? const [] : state.pendingDuesItems,
        clearError: true,
      );
    }
  }
}

final walletProvider = StateNotifierProvider<WalletNotifier, WalletState>((ref) {
  final repository = ref.watch(paymentRepositoryProvider);
  final socketService = ref.watch(socketServiceProvider);
  return WalletNotifier(repository, socketService);
});
