import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/app_snackbar.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/models/payment_models.dart';
import '../providers/payment_provider.dart';
import '../providers/wallet_provider.dart';

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  final TextEditingController _amountController = TextEditingController(
    text: '500',
  );
  static const List<int> _quickAmounts = [100, 250, 500, 1000];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(walletProvider.notifier).loadWallet();
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  String _formatDate(String isoString) {
    if (isoString.isEmpty) return '';
    try {
      final dt = DateTime.parse(isoString).toLocal();
      return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
    } catch (_) {
      return isoString;
    }
  }

  Future<void> _handleAddMoney() async {
    FocusScope.of(context).unfocus();
    final raw = _amountController.text.trim();
    final amount = double.tryParse(raw);

    if (amount == null || amount < 1) {
      AppSnackBar.showError(
        context,
        title: 'Invalid Amount',
        message: 'Please enter a valid amount (minimum ₹1).',
      );
      return;
    }
    if (amount > 50000) {
      AppSnackBar.showError(
        context,
        title: 'Amount Too High',
        message: 'Maximum single top-up allowed is ₹50,000.',
      );
      return;
    }

    final user = ref.read(authProvider).user;
    final initiated = await ref
        .read(paymentProvider.notifier)
        .initiateWalletTopup(
          amount: amount,
          userName: user?.fullName ?? '',
          userPhone: user?.phone ?? '',
          userEmail: user?.email ?? '',
        );

    if (!mounted) return;
    if (!initiated) {
      final err =
          ref.read(paymentProvider).errorMessage ??
          'Could not initiate wallet top-up.';
      AppSnackBar.showError(context, title: 'Top-Up Failed', message: err);
    }
  }

  Future<void> _handlePayDuesViaRazorpay(double amount) async {
    if (amount <= 0) return;
    final user = ref.read(authProvider).user;
    final initiated = await ref
        .read(paymentProvider.notifier)
        .initiateCancellationDuesPayment(
          amount: amount,
          userName: user?.fullName ?? '',
          userPhone: user?.phone ?? '',
          userEmail: user?.email ?? '',
        );
    if (!mounted) return;
    if (!initiated) {
      final err =
          ref.read(paymentProvider).errorMessage ??
          'Could not initiate dues payment.';
      AppSnackBar.showError(context, title: 'Payment Failed', message: err);
    }
  }

  Future<void> _handlePayDuesFromWallet(double amount) async {
    if (amount <= 0) return;
    final ok = await ref
        .read(paymentProvider.notifier)
        .payCancellationDuesWithWallet(amount: amount);
    if (!mounted) return;
    if (!ok) {
      final err =
          ref.read(paymentProvider).errorMessage ??
          'Could not pay cancellation dues from wallet.';
      AppSnackBar.showError(context, title: 'Payment Failed', message: err);
    }
  }

  @override
  Widget build(BuildContext context) {
    final walletState = ref.watch(walletProvider);
    final paymentState = ref.watch(paymentProvider);
    final isTopupProcessing =
        paymentState.isProcessing &&
        paymentState.purpose == PaymentFlowPurpose.walletTopup;
    final isDuesProcessing =
        paymentState.isProcessing &&
        paymentState.purpose == PaymentFlowPurpose.cancellationDues;

    ref.listen<PaymentState>(paymentProvider, (previous, next) {
      if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
      if (next.purpose != PaymentFlowPurpose.walletTopup &&
          next.purpose != PaymentFlowPurpose.cancellationDues) {
        return;
      }

      if (next.isSuccess && previous?.isSuccess != true) {
        final isDues = next.purpose == PaymentFlowPurpose.cancellationDues;
        AppSnackBar.showSuccess(
          context,
          title: isDues ? 'Dues Cleared' : 'Wallet Credited',
          message:
              next.successMessage ??
              (isDues
                  ? 'Pending cancellation dues paid successfully!'
                  : 'Money added to your wallet successfully!'),
        );
      } else if (next.errorMessage != null &&
          previous?.errorMessage != next.errorMessage) {
        AppSnackBar.showError(
          context,
          title: next.purpose == PaymentFlowPurpose.cancellationDues
              ? 'Dues Payment Notice'
              : 'Top-Up Notice',
          message: next.errorMessage!,
        );
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Ridonova Wallet',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.primary),
            onPressed: () => ref.read(walletProvider.notifier).loadWallet(),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () =>
              ref.read(walletProvider.notifier).loadWallet(showLoader: false),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            children: [
              // 1. Wallet Balance Hero Card
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F2B5C), AppColors.secondary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.secondary.withValues(alpha: 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Available Wallet Balance',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Gap(8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.verified_user_outlined,
                                color: Colors.white,
                                size: 13,
                              ),
                              Gap(4),
                              Text(
                                'Razorpay Secured',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Gap(12),
                    if (walletState.isLoading &&
                        walletState.transactions.isEmpty)
                      const SizedBox(
                        height: 36,
                        width: 36,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    else
                      Text(
                        '₹${walletState.balance.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    const Gap(6),
                    const Text(
                      'Use wallet balance or top up anytime via UPI, Cards & NetBanking.',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Gap(20),

              // 1.5 Pending Cancellation Dues Card (Option 1 Flow)
              if (walletState.hasPendingDues) ...[
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFFDE68A), width: 1.4),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.receipt_long_rounded,
                              color: Color(0xFFB45309),
                              size: 20,
                            ),
                          ),
                          const Gap(10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Pending Cancellation Dues',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF92400E),
                                  ),
                                ),
                                Text(
                                  'Auto-included in next ride or pay now',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: Colors.brown.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '₹${walletState.pendingDues.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFB45309),
                            ),
                          ),
                        ],
                      ),
                      if (walletState.pendingDuesItems.isNotEmpty) ...[
                        const Gap(12),
                        ...walletState.pendingDuesItems.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.rideNumber ?? 'Cancelled Ride'} • ${item.reason}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF78350F),
                                    ),
                                  ),
                                ),
                                const Gap(8),
                                Text(
                                  '₹${item.amount.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF92400E),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const Gap(14),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFD97706),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: isDuesProcessing
                              ? null
                              : () => _handlePayDuesViaRazorpay(walletState.pendingDues),
                          icon: isDuesProcessing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.payment_rounded, size: 18),
                          label: Text(
                            isDuesProcessing
                                ? 'Processing...'
                                : 'Pay ₹${walletState.pendingDues.toStringAsFixed(2)} via Razorpay',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                          ),
                        ),
                      ),
                      if (walletState.canPayDuesWithWallet) ...[
                        const Gap(8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF92400E),
                              side: const BorderSide(color: Color(0xFFD97706)),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: isDuesProcessing
                                ? null
                                : () => _handlePayDuesFromWallet(walletState.pendingDues),
                            icon: const Icon(Icons.account_balance_wallet_outlined, size: 17),
                            label: const Text(
                              'Pay Using Wallet Balance',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Gap(20),
              ],

              // 2. Add Money Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.grey.shade200),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Add Money to Wallet',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Gap(12),
                    TextField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        prefixText: '₹ ',
                        prefixStyle: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                        hintText: 'Enter amount',
                        filled: true,
                        fillColor: AppColors.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                            width: 1.8,
                          ),
                        ),
                      ),
                    ),
                    const Gap(12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _quickAmounts.map((amt) {
                        return ActionChip(
                          label: Text(
                            '+ ₹$amt',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.primary,
                            ),
                          ),
                          backgroundColor: AppColors.primary.withValues(
                            alpha: 0.1,
                          ),
                          side: BorderSide(
                            color: AppColors.primary.withValues(alpha: 0.25),
                          ),
                          onPressed: () {
                            _amountController.text = amt.toString();
                          },
                        );
                      }).toList(),
                    ),
                    const Gap(16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: isTopupProcessing ? null : _handleAddMoney,
                        icon: isTopupProcessing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.add_card_outlined),
                        label: Text(
                          isTopupProcessing
                              ? 'Processing Top-Up...'
                              : 'Add Money via Razorpay',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Gap(24),

              // 3. Wallet Ledger Header
              const Text(
                'Wallet Transactions',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const Gap(12),

              if (walletState.isLoading && walletState.transactions.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else if (walletState.errorMessage != null &&
                  walletState.transactions.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: AppColors.error,
                        size: 40,
                      ),
                      const Gap(10),
                      Text(
                        walletState.errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const Gap(12),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(120, 44),
                        ),
                        onPressed: () =>
                            ref.read(walletProvider.notifier).loadWallet(),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              else if (walletState.transactions.isEmpty)
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 48,
                        color: Colors.grey.shade400,
                      ),
                      const Gap(10),
                      const Text(
                        'No wallet transactions yet',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Gap(4),
                      const Text(
                        'Your top-ups and wallet activity will appear here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                ...walletState.transactions.map(
                  (tx) => _WalletTransactionCard(
                    tx: tx,
                    formattedDate: _formatDate(tx.createdAt),
                  ),
                ),
                if (walletState.hasMore)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: OutlinedButton(
                      onPressed: walletState.isLoadingMore
                          ? null
                          : () => ref
                                .read(walletProvider.notifier)
                                .loadMoreTransactions(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: walletState.isLoadingMore
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Load More Transactions'),
                    ),
                  ),
              ],
              const Gap(24),
            ],
          ),
        ),
      ),
    );
  }
}

class _WalletTransactionCard extends StatelessWidget {
  final WalletTransactionModel tx;
  final String formattedDate;

  const _WalletTransactionCard({required this.tx, required this.formattedDate});

  @override
  Widget build(BuildContext context) {
    final isCredit = tx.isCredit;
    final accentColor = isCredit ? AppColors.success : AppColors.error;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isCredit
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              color: accentColor,
              size: 20,
            ),
          ),
          const Gap(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.description,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const Gap(3),
                if (formattedDate.isNotEmpty)
                  Text(
                    formattedDate,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                if (tx.paymentId != null && tx.paymentId!.isNotEmpty) ...[
                  const Gap(2),
                  Text(
                    'Ref: ${tx.paymentId}',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: Colors.grey.shade600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const Gap(10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isCredit ? '+' : '-'}₹${tx.amount.toStringAsFixed(2)}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: accentColor,
                ),
              ),
              if (tx.balanceAfter != null) ...[
                const Gap(3),
                Text(
                  'Bal: ₹${tx.balanceAfter!.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
