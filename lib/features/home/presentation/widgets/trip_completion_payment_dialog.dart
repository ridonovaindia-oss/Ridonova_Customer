import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/app_snackbar.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../data/models/pending_ride_payment_model.dart';
import '../../data/models/ride_models.dart';
import '../../providers/payment_provider.dart';
import '../../providers/ride_provider.dart';
import '../../providers/wallet_provider.dart';
import '../support/help_support_screen.dart';
import 'ride_invoice_bottom_sheet.dart';

String formatRupees(double amount) => amount % 1 == 0 ? amount.toStringAsFixed(0) : amount.toStringAsFixed(2);

/// Pay the fare: right after the trip, or later when the captain reported it as not received ([isPending])
class TripCompletionPaymentDialog extends ConsumerStatefulWidget {
  final String rideId;
  final double fare;
  final String captainName;
  final bool isPending;

  TripCompletionPaymentDialog({super.key, required RideModel ride})
    : rideId = ride.rideId,
      fare = ride.fare,
      captainName = ride.captain?.name ?? 'Captain',
      isPending = false;

  TripCompletionPaymentDialog.pending({super.key, required PendingRidePaymentModel payment})
    : rideId = payment.rideId,
      fare = payment.amount,
      captainName = payment.driverName,
      isPending = true;

  static bool _isOpen = false;

  static Future<bool?> show(BuildContext context, RideModel ride) => _open(context, TripCompletionPaymentDialog(ride: ride));

  static Future<bool?> showPending(BuildContext context, PendingRidePaymentModel payment) =>
      _open(context, TripCompletionPaymentDialog.pending(payment: payment));

  /// One payment sheet at a time
  static Future<bool?> _open(BuildContext context, TripCompletionPaymentDialog dialog) async {
    if (_isOpen) return null;
    _isOpen = true;
    try {
      return await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        isDismissible: false,
        enableDrag: false,
        backgroundColor: Colors.transparent,
        // The phone's back button must not close the fare screen of a trip that just ended
        builder: (ctx) => PopScope(canPop: dialog.isPending, child: dialog),
      );
    } finally {
      _isOpen = false;
    }
  }

  @override
  ConsumerState<TripCompletionPaymentDialog> createState() => _TripCompletionPaymentDialogState();
}

class _TripCompletionPaymentDialogState extends ConsumerState<TripCompletionPaymentDialog> {
  late String _selectedPaymentMode; // 'wallet', 'cash', or 'upi'
  bool _hasPopped = false;

  void _safePop(bool result) {
    if (_hasPopped || !mounted) return;
    _hasPopped = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(result);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    final preferred = ref.read(rideProvider).selectedPaymentMethod.toLowerCase();
    if (widget.isPending) {
      _selectedPaymentMode = 'upi';
    } else if (preferred == 'wallet') {
      _selectedPaymentMode = 'wallet';
    } else if (preferred == 'upi' || preferred == 'online' || preferred == 'razorpay') {
      _selectedPaymentMode = 'upi';
    } else {
      _selectedPaymentMode = 'cash';
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(walletProvider.notifier).loadWallet(showLoader: false);
      final current = ref.read(paymentProvider);
      if (!current.isProcessing) {
        ref.read(paymentProvider.notifier).resetState();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final paymentState = ref.watch(paymentProvider);
    final walletState = ref.watch(walletProvider);
    final user = ref.watch(authProvider).user;
    final fareAmount = widget.fare;
    final captainName = widget.captainName;
    final isProcessing = paymentState.isProcessing;
    final hasEnoughWallet = walletState.balance >= fareAmount;
    // Coupon covered the whole fare: no payment method is needed
    final nothingToPay = fareAmount <= 0;
    final deficit = (fareAmount - walletState.balance).clamp(0.0, 999999.0);

    // Listen to payment verification & wallet topup outcomes
    ref.listen<PaymentState>(paymentProvider, (previous, next) {
      if (next.purpose == PaymentFlowPurpose.ridePayment) {
        if (next.isSuccess && previous?.isSuccess != true) {
          _safePop(true);
        } else if (next.errorMessage != null && previous?.errorMessage != next.errorMessage) {
          AppSnackBar.showError(context, title: 'Payment Notice', message: next.errorMessage!);
        }
      } else if (next.purpose == PaymentFlowPurpose.walletTopup) {
        if (next.isSuccess && previous?.isSuccess != true) {
          if (context.mounted) {
            AppSnackBar.showSuccess(
              context,
              title: 'Wallet Recharged! 🎉',
              message: '₹${next.amountAdded?.toStringAsFixed(0) ?? deficit.toStringAsFixed(0)} added to wallet! You can now pay your ride fare.',
            );
          }
        } else if (next.errorMessage != null && previous?.errorMessage != next.errorMessage) {
          AppSnackBar.showError(context, title: 'Recharge Error', message: next.errorMessage!);
        }
      }
    });

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            // Header
            Row(
              children: [
                Icon(
                  widget.isPending ? Icons.error_outline : Icons.check_circle,
                  color: widget.isPending ? AppColors.error : AppColors.success,
                  size: 28,
                ),
                const Gap(10),
                Expanded(
                  child: Text(
                    widget.isPending ? 'Previous ride payment pending' : 'Trip Completed! 🎉',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                ),
                if (widget.isPending)
                  IconButton(icon: const Icon(Icons.close), tooltip: 'Later', onPressed: isProcessing ? null : () => _safePop(false)),
              ],
            ),
            const Gap(6),
            Text(
              widget.isPending
                  ? 'Captain $captainName has not received the payment for your last ride. Please pay it to book your next ride.'
                  : nothingToPay
                  ? 'You have safely reached your destination. Your coupon covered the full fare, so there is nothing to pay.'
                  : 'You have safely reached your destination. Please select your payment method to complete the ride.',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const Gap(16),

            // Fare Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Ride Fare', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                      const Gap(2),
                      Text(
                        'Captain $captainName',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                  Text(
                    '₹${fareAmount.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.primary),
                  ),
                ],
              ),
            ),
            const Gap(6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.receipt_long_outlined, size: 14, color: AppColors.primary),
                label: const Text(
                  '📄 View Trip Receipt & Tax Invoice',
                  style: TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.bold),
                ),
                onPressed: () {
                  RideInvoiceBottomSheet.show(context, rideId: widget.rideId);
                },
              ),
            ),
            const Gap(14),

            if (!nothingToPay) ...[
            const Text(
              'Choose Payment Option:',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const Gap(12),

            // Option 1: Ridonova Wallet
            GestureDetector(
              onTap: () {
                setState(() {
                  _selectedPaymentMode = 'wallet';
                });
              },
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _selectedPaymentMode == 'wallet' ? AppColors.primary : Colors.grey.shade300,
                    width: _selectedPaymentMode == 'wallet' ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _selectedPaymentMode == 'wallet' ? AppColors.primary.withValues(alpha: 0.12) : Colors.grey.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.account_balance_wallet,
                        color: _selectedPaymentMode == 'wallet' ? AppColors.primary : AppColors.textSecondary,
                        size: 22,
                      ),
                    ),
                    const Gap(12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text('Ridonova Wallet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                              const Gap(8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: hasEnoughWallet ? Colors.green.shade50 : Colors.amber.shade50,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: hasEnoughWallet ? Colors.green.shade300 : Colors.amber.shade300,
                                    width: 0.6,
                                  ),
                                ),
                                child: Text(
                                  hasEnoughWallet ? 'Sufficient' : 'Low Balance',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: hasEnoughWallet ? Colors.green.shade800 : Colors.amber.shade900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Gap(2),
                          Text(
                            'Balance: ₹${walletState.balance.toStringAsFixed(2)}${!hasEnoughWallet ? ' (Deficit: ₹${deficit.toStringAsFixed(0)})' : ' • 1-tap instant'}',
                            style: TextStyle(
                              fontSize: 12,
                              color: hasEnoughWallet ? AppColors.textSecondary : Colors.amber.shade900,
                              fontWeight: hasEnoughWallet ? FontWeight.normal : FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      _selectedPaymentMode == 'wallet' ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      color: _selectedPaymentMode == 'wallet' ? AppColors.primary : Colors.grey,
                    ),
                  ],
                ),
              ),
            ),
            const Gap(10),

            // Option 2: Cash (only right after the trip, while the captain is there)
            if (!widget.isPending) GestureDetector(
              onTap: () {
                setState(() {
                  _selectedPaymentMode = 'cash';
                });
              },
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _selectedPaymentMode == 'cash' ? AppColors.primary : Colors.grey.shade300,
                    width: _selectedPaymentMode == 'cash' ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _selectedPaymentMode == 'cash' ? AppColors.primary.withValues(alpha: 0.12) : Colors.grey.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.payments_outlined,
                        color: _selectedPaymentMode == 'cash' ? AppColors.primary : AppColors.textSecondary,
                        size: 22,
                      ),
                    ),
                    const Gap(12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Pay Cash to Captain', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          Text('Handover exact cash amount to driver', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    Icon(
                      _selectedPaymentMode == 'cash' ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      color: _selectedPaymentMode == 'cash' ? AppColors.primary : Colors.grey,
                    ),
                  ],
                ),
              ),
            ),
            const Gap(10),

            // Option 3: UPI / Razorpay Online
            GestureDetector(
              onTap: () {
                setState(() {
                  _selectedPaymentMode = 'upi';
                });
              },
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _selectedPaymentMode == 'upi' ? AppColors.primary : Colors.grey.shade300,
                    width: _selectedPaymentMode == 'upi' ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _selectedPaymentMode == 'upi' ? AppColors.primary.withValues(alpha: 0.12) : Colors.grey.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.qr_code_2_outlined,
                        color: _selectedPaymentMode == 'upi' ? AppColors.primary : AppColors.textSecondary,
                        size: 22,
                      ),
                    ),
                    const Gap(12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('UPI / Online Payment (Razorpay)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          Text('Google Pay, PhonePe, Paytm, Cards', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    Icon(
                      _selectedPaymentMode == 'upi' ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      color: _selectedPaymentMode == 'upi' ? AppColors.primary : Colors.grey,
                    ),
                  ],
                ),
              ),
            ),
            const Gap(22),
            ],

            // Action Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: isProcessing
                    ? null
                    : () async {
                        if (nothingToPay) {
                          _safePop(true);
                          return;
                        }
                        if (_selectedPaymentMode == 'wallet') {
                          if (hasEnoughWallet) {
                            // Pay ride from wallet balance
                            await ref.read(paymentProvider.notifier).payRideWithWallet(
                                  rideId: widget.rideId,
                                  amount: fareAmount,
                                );
                          } else {
                            // Top up deficit into wallet via Razorpay
                            await ref.read(paymentProvider.notifier).initiateWalletTopup(
                                  amount: deficit > 0 ? deficit : 100.0,
                                  userName: user?.fullName ?? '',
                                  userPhone: user?.phone ?? '',
                                  userEmail: user?.email ?? '',
                                );
                          }
                        } else if (_selectedPaymentMode == 'cash') {
                          // Cash Payment completed
                          _safePop(true);
                        } else {
                          // UPI / Razorpay Online Payment
                          await ref.read(paymentProvider.notifier).initiateRazorpayPayment(
                                amount: fareAmount,
                                rideId: widget.rideId,
                                userName: user?.fullName ?? '',
                                userPhone: user?.phone ?? '',
                                userEmail: user?.email ?? '',
                              );
                        }
                      },
                child: isProcessing
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text(
                        nothingToPay
                            ? 'Continue & Rate Captain'
                            : _selectedPaymentMode == 'wallet'
                            ? (hasEnoughWallet
                                ? 'Pay ₹${fareAmount % 1 == 0 ? fareAmount.toStringAsFixed(0) : fareAmount.toStringAsFixed(2)} via Wallet${widget.isPending ? '' : ' & Rate Captain'}'
                                : 'Top Up ₹${deficit.toStringAsFixed(0)} & Pay via Wallet')
                            : (_selectedPaymentMode == 'cash'
                                ? 'Pay Cash (₹${fareAmount % 1 == 0 ? fareAmount.toStringAsFixed(0) : fareAmount.toStringAsFixed(2)}) & Rate Captain'
                                : 'Pay ₹${fareAmount % 1 == 0 ? fareAmount.toStringAsFixed(0) : fareAmount.toStringAsFixed(2)} via UPI / Razorpay'),
                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
            if (widget.isPending)
              Center(
                child: TextButton(
                  onPressed: isProcessing
                      ? null
                      : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HelpSupportScreen())),
                  child: const Text('Already paid in cash? Contact support', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                ),
              ),
          ],
        ),
      ),
    ),
  );
  }
}
