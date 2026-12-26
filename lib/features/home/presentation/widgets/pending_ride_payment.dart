import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/app_snackbar.dart';
import '../../data/models/pending_ride_payment_model.dart';
import '../../providers/pending_ride_payment_provider.dart';
import 'trip_completion_payment_dialog.dart';

/// Ask the rider to pay the previous ride, then allow booking again
Future<void> showPendingRidePayment(BuildContext context, WidgetRef ref, PendingRidePaymentModel pending) async {
  final notifier = ref.read(pendingRidePaymentProvider.notifier);
  final paid = await TripCompletionPaymentDialog.showPending(context, pending);
  await notifier.refresh();
  if (paid == true && context.mounted) {
    AppSnackBar.showSuccess(context, title: 'Payment Received', message: 'Your previous ride is paid. You can book a ride now.');
  }
}

/// Reminder on the booking screen while a previous ride is unpaid
class PendingRidePaymentBanner extends ConsumerWidget {
  const PendingRidePaymentBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingRidePaymentProvider);
    if (pending == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => showPendingRidePayment(context, ref, pending),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.error_outline, color: AppColors.error, size: 20),
                const Gap(10),
                Expanded(
                  child: Text(
                    'Previous ride payment pending: ₹${formatRupees(pending.amount)}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                ),
                const Gap(8),
                const Text('Pay now', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.error)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
