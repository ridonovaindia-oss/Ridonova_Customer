import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../../core/constants/app_colors.dart';
import '../../data/models/ride_models.dart';
import '../../providers/ride_provider.dart';

class CancelRideBottomSheet extends ConsumerStatefulWidget {
  final String? rideId;

  const CancelRideBottomSheet({super.key, this.rideId});

  /// Displays the modal bottom sheet and returns the selected [CancelReasonModel],
  /// or `null` if the user dismissed or tapped "Don't Cancel".
  static Future<CancelReasonModel?> show(
    BuildContext context, {
    String? rideId,
  }) {
    return showModalBottomSheet<CancelReasonModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CancelRideBottomSheet(rideId: rideId),
    );
  }

  @override
  ConsumerState<CancelRideBottomSheet> createState() => _CancelRideBottomSheetState();
}

class _CancelRideBottomSheetState extends ConsumerState<CancelRideBottomSheet> {
  String? _selectedCode;
  String? _selectedLabel;
  final TextEditingController _otherController = TextEditingController();

  @override
  void dispose() {
    _otherController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reasonsAsync = ref.watch(cancelReasonsProvider);
    final previewAsync = (widget.rideId != null && widget.rideId!.isNotEmpty)
        ? ref.watch(cancelPreviewProvider(widget.rideId!))
        : null;
    final preview = previewAsync?.valueOrNull;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 12,
        left: 20,
        right: 20,
        bottom: bottomInset > 0 ? bottomInset + 16 : 24,
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const Gap(16),

          // Header Icon & Title
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.error,
                  size: 26,
                ),
              ),
              const Gap(14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Cancel Ride?',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Gap(2),
                    Text(
                      'Please select why you want to cancel.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Gap(14),
          if (previewAsync != null) ...[
            previewAsync.when(
              data: (data) => data == null ? const SizedBox.shrink() : _buildFeePreviewBanner(data),
              loading: () => Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                    ),
                    Gap(10),
                    Text(
                      'Checking cancellation fee policy...',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              error: (_, _) => const SizedBox.shrink(),
            ),
          ],
          const Divider(height: 1),

          // Reasons List
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: reasonsAsync.when(
                data: (reasons) => _buildReasonsList(reasons),
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                ),
                error: (e, stack) => _buildFallbackList(),
              ),
            ),
          ),

          const Divider(height: 1),
          const Gap(16),

          // Action Buttons: "Don't Cancel" vs "Cancel Ride"
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                  onPressed: () => Navigator.pop(context, null),
                  child: const Text(
                    "Don't Cancel",
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const Gap(12),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: Size.zero,
                    backgroundColor: AppColors.error,
                    disabledBackgroundColor: Colors.grey.shade300,
                    foregroundColor: Colors.white,
                    disabledForegroundColor: Colors.grey.shade600,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _selectedCode == null
                      ? null
                      : () {
                          final finalLabel = (_selectedCode == 'other' &&
                                  _otherController.text.trim().isNotEmpty)
                              ? _otherController.text.trim()
                              : _selectedLabel!;
                          Navigator.pop(
                            context,
                            CancelReasonModel(
                              code: _selectedCode!,
                              label: finalLabel,
                            ),
                          );
                        },
                  child: Text(
                    (preview != null && !preview.free && preview.fee > 0)
                        ? 'Cancel (₹${preview.fee.toStringAsFixed(0)} Fee)'
                        : 'Cancel Ride',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReasonsList(List<CancelReasonModel> reasons) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...reasons.map((reason) {
          final isSelected = _selectedCode == reason.code;
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                setState(() {
                  _selectedCode = reason.code;
                  _selectedLabel = reason.label;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.error.withValues(alpha: 0.06)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? AppColors.error : Colors.grey.shade200,
                    width: isSelected ? 1.4 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? AppColors.error : Colors.grey.shade400,
                          width: 2,
                        ),
                      ),
                      child: isSelected
                          ? Center(
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.error,
                                ),
                              ),
                            )
                          : null,
                    ),
                    const Gap(12),
                    Expanded(
                      child: Text(
                        reason.label,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.normal,
                          color: isSelected
                              ? AppColors.textPrimary
                              : AppColors.textPrimary.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),

        // If 'other' reason is selected, show animated custom explanation text field
        if (_selectedCode == 'other') ...[
          const Gap(6),
          TextField(
            controller: _otherController,
            maxLines: 2,
            maxLength: 120,
            decoration: InputDecoration(
              hintText: 'Please describe your reason (optional)...',
              hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              filled: true,
              fillColor: Colors.grey.shade50,
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.error),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFeePreviewBanner(CancelPreviewModel preview) {
    final isFree = preview.free || preview.fee <= 0;
    final bgColor = isFree ? const Color(0xFFECFDF5) : const Color(0xFFFFFBEB);
    final borderColor = isFree ? const Color(0xFFA7F3D0) : const Color(0xFFFDE68A);
    final accentColor = isFree ? const Color(0xFF047857) : const Color(0xFFB45309);

    String headline;
    if (isFree) {
      if (preview.freeWindowRemainingSeconds > 0) {
        final mins = preview.freeWindowRemainingSeconds ~/ 60;
        final secs = preview.freeWindowRemainingSeconds % 60;
        final formatted = mins > 0
            ? '${mins}m ${secs.toString().padLeft(2, '0')}s'
            : '${secs}s';
        headline = 'Free Cancellation — ₹0 ($formatted left)';
      } else {
        headline = 'Free Cancellation — ₹0 Fee';
      }
    } else if (preview.waitingCharge > 0) {
      headline =
          'Cancellation Fee: ₹${preview.fee.toStringAsFixed(0)} (Base ₹${preview.baseCancellationFee.toStringAsFixed(0)} + Waiting ₹${preview.waitingCharge.toStringAsFixed(0)})';
    } else {
      headline = 'Cancellation Fee: ₹${preview.fee.toStringAsFixed(0)}';
    }

    final subtext = preview.paymentNote.isNotEmpty
        ? preview.paymentNote
        : preview.message;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isFree ? Icons.check_circle_outline_rounded : Icons.info_outline_rounded,
            color: accentColor,
            size: 18,
          ),
          const Gap(8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  headline,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: accentColor,
                  ),
                ),
                if (subtext.isNotEmpty) ...[
                  const Gap(3),
                  Text(
                    subtext,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: accentColor.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackList() {
    const fallbackReasons = [
      CancelReasonModel(code: 'driver_delayed', label: 'Captain is taking too long to arrive'),
      CancelReasonModel(code: 'driver_asked_cancel', label: 'Captain requested to cancel'),
      CancelReasonModel(code: 'wrong_address', label: 'Entered wrong pickup or drop location'),
      CancelReasonModel(code: 'change_of_plans', label: 'Change of plans / No longer needed'),
      CancelReasonModel(code: 'other', label: 'Other reason'),
    ];
    return _buildReasonsList(fallbackReasons);
  }
}
