import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/app_snackbar.dart';
import '../data/models/payment_models.dart';
import '../providers/payment_history_provider.dart';

class PaymentHistoryScreen extends ConsumerStatefulWidget {
  const PaymentHistoryScreen({super.key});

  @override
  ConsumerState<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends ConsumerState<PaymentHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(paymentHistoryProvider.notifier).loadHistory();
    });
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

  Color _statusColor(PaymentHistoryItemModel item) {
    if (item.isRefunded) return Colors.blue.shade700;
    if (item.isPaid) return AppColors.success;
    final s = item.status.toLowerCase();
    if (s.contains('fail') || s.contains('cancel')) return AppColors.error;
    return Colors.orange.shade700;
  }

  void _openPaymentDetailSheet(PaymentHistoryItemModel item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => _PaymentDetailSheet(
        item: item,
        formattedDate: _formatDate(item.createdAt),
        onRequestRefund: () {
          Navigator.pop(sheetCtx);
          _showRefundDialog(item);
        },
      ),
    );
  }

  Future<void> _showRefundDialog(PaymentHistoryItemModel item) async {
    final refundRes = await showDialog<RazorpayRefundResponse?>(
      context: context,
      builder: (_) => _RefundDialog(item: item),
    );
    if (!mounted || refundRes == null) return;
    AppSnackBar.showSuccess(
      context,
      title: 'Refund Initiated',
      message: 'Refund ${refundRes.refundId} (${refundRes.status}) for ₹${refundRes.amount.toStringAsFixed(2)} processed.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(paymentHistoryProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Payment History',
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 18),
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
            onPressed: () => ref.read(paymentHistoryProvider.notifier).loadHistory(),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => ref.read(paymentHistoryProvider.notifier).loadHistory(showLoader: false),
          child: state.isLoading && state.payments.isEmpty
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : state.errorMessage != null && state.payments.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(24),
                      children: [
                        const SizedBox(height: 100),
                        const Icon(Icons.error_outline, color: AppColors.error, size: 54),
                        const Gap(12),
                        Text(
                          state.errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
                        ),
                        const Gap(16),
                        Center(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(140, 44),
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            ),
                            onPressed: () => ref.read(paymentHistoryProvider.notifier).loadHistory(),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Try Again'),
                          ),
                        ),
                      ],
                    )
                  : state.payments.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 140),
                            Center(
                              child: Column(
                                children: [
                                  Icon(Icons.receipt_long_outlined, size: 60, color: Colors.grey.shade400),
                                  const Gap(12),
                                  const Text(
                                    'No payments yet',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                  ),
                                  const Gap(4),
                                  const Text(
                                    'Your Razorpay ride and wallet payments will appear here.',
                                    style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          itemCount: state.payments.length + (state.hasMore ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == state.payments.length) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 6, bottom: 20),
                                child: OutlinedButton(
                                  onPressed: state.isLoadingMore ? null : () => ref.read(paymentHistoryProvider.notifier).loadMore(),
                                  child: state.isLoadingMore
                                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                      : const Text('Load More Payments'),
                                ),
                              );
                            }

                            final item = state.payments[index];
                            final badgeColor = _statusColor(item);

                            return GestureDetector(
                              onTap: () => _openPaymentDetailSheet(item),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: Colors.grey.shade200),
                                  boxShadow: [
                                    BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 3)),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            item.displayPurpose,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: badgeColor.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            item.status.toUpperCase(),
                                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: badgeColor),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Gap(8),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '₹${item.amount.toStringAsFixed(2)}',
                                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                                        ),
                                        if (_formatDate(item.createdAt).isNotEmpty)
                                          Text(
                                            _formatDate(item.createdAt),
                                            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                          ),
                                      ],
                                    ),
                                    if (item.orderId.isNotEmpty || (item.rideId != null && item.rideId!.isNotEmpty)) ...[
                                      const Gap(8),
                                      const Divider(height: 1),
                                      const Gap(8),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              item.orderId.isNotEmpty ? 'Order: ${item.orderId}' : 'Payment: ${item.paymentId}',
                                              style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const Text(
                                            'Details ›',
                                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
        ),
      ),
    );
  }
}

class _PaymentDetailSheet extends ConsumerStatefulWidget {
  final PaymentHistoryItemModel item;
  final String formattedDate;
  final VoidCallback onRequestRefund;

  const _PaymentDetailSheet({
    required this.item,
    required this.formattedDate,
    required this.onRequestRefund,
  });

  @override
  ConsumerState<_PaymentDetailSheet> createState() => _PaymentDetailSheetState();
}

class _PaymentDetailSheetState extends ConsumerState<_PaymentDetailSheet> {
  PaymentStatusModel? _liveStatus;

  @override
  Widget build(BuildContext context) {
    final historyState = ref.watch(paymentHistoryProvider);
    final item = widget.item;
    final activeStatus = _liveStatus?.status ?? item.status;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const Gap(16),
            Text(
              item.displayPurpose,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const Gap(4),
            Text(
              '₹${item.amount.toStringAsFixed(2)} • ${activeStatus.toUpperCase()}',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.primary),
            ),
            const Gap(16),
            const Divider(height: 1),
            const Gap(14),
            _DetailRow(label: 'Order ID', value: item.orderId.isNotEmpty ? item.orderId : '-'),
            _DetailRow(label: 'Payment ID', value: item.paymentId.isNotEmpty ? item.paymentId : '-'),
            if (item.rideId != null && item.rideId!.isNotEmpty) _DetailRow(label: 'Ride ID', value: item.rideId!),
            _DetailRow(label: 'Method', value: item.paymentMethod.toUpperCase()),
            if (widget.formattedDate.isNotEmpty) _DetailRow(label: 'Date', value: widget.formattedDate),
            if (item.refundId != null && item.refundId!.isNotEmpty)
              _DetailRow(
                label: 'Refund',
                value: '${item.refundId} (${item.refundStatus ?? 'processed'})',
              ),
            if (_liveStatus != null) ...[
              const Gap(8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.sync, size: 16, color: AppColors.primary),
                    const Gap(8),
                    Expanded(
                      child: Text(
                        'Live Razorpay Status: ${_liveStatus!.status.toUpperCase()}',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const Gap(20),
            Row(
              children: [
                if (item.orderId.isNotEmpty)
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 46),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: historyState.isCheckingStatus
                          ? null
                          : () async {
                              final status = await ref.read(paymentHistoryProvider.notifier).checkOrderStatus(item.orderId);
                              if (!context.mounted) return;
                              if (status != null) {
                                setState(() => _liveStatus = status);
                              } else {
                                final err = ref.read(paymentHistoryProvider).errorMessage ?? 'Could not fetch live status.';
                                AppSnackBar.showError(context, title: 'Status Check Failed', message: err);
                              }
                            },
                      icon: historyState.isCheckingStatus
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.verified_outlined, size: 18),
                      label: const Text('Check Status'),
                    ),
                  ),
                if (item.orderId.isNotEmpty && item.canRequestRefund) const Gap(12),
                if (item.canRequestRefund)
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 46),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: widget.onRequestRefund,
                      icon: const Icon(Icons.replay_outlined, size: 18),
                      label: const Text('Request Refund'),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
          const Gap(12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _RefundDialog extends ConsumerStatefulWidget {
  final PaymentHistoryItemModel item;

  const _RefundDialog({required this.item});

  @override
  ConsumerState<_RefundDialog> createState() => _RefundDialogState();
}

class _RefundDialogState extends ConsumerState<_RefundDialog> {
  bool _isFullRefund = true;
  late final TextEditingController _amountController;
  late final TextEditingController _reasonController;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(text: widget.item.amount.toStringAsFixed(2));
    _reasonController = TextEditingController(text: 'Ride cancelled');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final historyState = ref.watch(paymentHistoryProvider);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Request Refund', style: TextStyle(fontWeight: FontWeight.bold)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Order: ${widget.item.orderId}',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const Gap(12),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Full Refund', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              subtitle: Text('₹${widget.item.amount.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12)),
              value: _isFullRefund,
              activeTrackColor: AppColors.primary,
              onChanged: (val) => setState(() => _isFullRefund = val),
            ),
            if (!_isFullRefund) ...[
              const Gap(8),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Partial Refund Amount (₹)',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
            const Gap(12),
            TextField(
              controller: _reasonController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Reason',
                hintText: 'e.g. Ride cancelled',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: historyState.isRefunding ? null : () => Navigator.pop(context),
          child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 42),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: historyState.isRefunding
              ? null
              : () async {
                  double? partialAmount;
                  if (!_isFullRefund) {
                    partialAmount = double.tryParse(_amountController.text.trim());
                    if (partialAmount == null || partialAmount <= 0 || partialAmount > widget.item.amount) {
                      AppSnackBar.showError(
                        context,
                        title: 'Invalid Amount',
                        message: 'Enter an amount between ₹1 and ₹${widget.item.amount.toStringAsFixed(2)}.',
                      );
                      return;
                    }
                  }

                  final refundRes = await ref.read(paymentHistoryProvider.notifier).submitRefund(
                        orderId: widget.item.orderId,
                        amount: _isFullRefund ? null : partialAmount,
                        reason: _reasonController.text.trim().isNotEmpty ? _reasonController.text.trim() : 'Ride cancelled',
                      );

                  if (!context.mounted) return;
                  if (refundRes != null) {
                    Navigator.pop(context, refundRes);
                  } else {
                    Navigator.pop(context);
                    final err = ref.read(paymentHistoryProvider).errorMessage ?? 'Refund request failed.';
                    AppSnackBar.showError(context, title: 'Refund Failed', message: err);
                  }
                },
          child: historyState.isRefunding
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Text('Submit Refund'),
        ),
      ],
    );
  }
}
