import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/app_snackbar.dart';
import '../data/models/lost_item_model.dart';
import '../providers/lost_item_provider.dart';
import 'support/create_ticket_screen.dart';

class LostItemsScreen extends ConsumerStatefulWidget {
  const LostItemsScreen({super.key});

  @override
  ConsumerState<LostItemsScreen> createState() => _LostItemsScreenState();
}

class _LostItemsScreenState extends ConsumerState<LostItemsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(lostItemProvider.notifier).loadLostItems();
    });
  }

  String _formatDate(String? isoString) {
    if (isoString == null || isoString.isEmpty) return '';
    try {
      final dateTime = DateTime.parse(isoString).toLocal();
      return DateFormat('dd MMM yyyy, hh:mm a').format(dateTime);
    } catch (_) {
      return isoString;
    }
  }

  Future<void> _callCaptain(BuildContext context, String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^\d+]'), '');
    final uri = Uri.parse('tel:$cleanPhone');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        if (context.mounted) {
          AppSnackBar.showError(context, title: 'Call Failed', message: 'Could not place call to $phone');
        }
      }
    } catch (_) {
      if (context.mounted) {
        AppSnackBar.showError(context, title: 'Notice', message: 'Unable to open phone dialer.');
      }
    }
  }

  Future<void> _confirmItemReceived(BuildContext context, LostItemModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.verified_rounded, color: Colors.teal, size: 22),
            Gap(8),
            Expanded(
              child: Text(
                'Confirm Item Received?',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Text(
          'Did ${_formatCaptainDisplay(item)} hand over your ${item.category.label}? Confirming will mark this report as Returned and close the handover.',
          style: const TextStyle(fontSize: 13.5, color: AppColors.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Not Yet'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.check_rounded, size: 18),
            label: const Text('Yes, Received'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final ok = await ref
        .read(lostItemProvider.notifier)
        .confirmItemReturned(lostItemId: item.id);

    if (!context.mounted) return;
    final state = ref.read(lostItemProvider);
    if (ok) {
      AppSnackBar.showSuccess(
        context,
        title: 'Handover Completed',
        message: 'Your item has been marked as Returned.',
      );
    } else {
      AppSnackBar.showError(
        context,
        title: 'Update Failed',
        message: state.errorMessage ?? 'Could not confirm return. Please try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lostItemState = ref.watch(lostItemProvider);
    final items = lostItemState.items;
    final isLoading = lostItemState.isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Lost & Found Items',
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
            icon: isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                  )
                : const Icon(Icons.refresh_rounded, color: AppColors.textPrimary),
            tooltip: 'Refresh',
            onPressed: isLoading ? null : () => ref.read(lostItemProvider.notifier).loadLostItems(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(lostItemProvider.notifier).loadLostItems(),
        child: isLoading && items.isEmpty
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : items.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 140),
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.luggage_outlined, size: 64, color: Colors.grey.shade400),
                            ),
                            const Gap(18),
                            const Text(
                              'No Lost Items Reported',
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                            ),
                            const Gap(8),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 40),
                              child: Text(
                                'Items reported lost from your completed rides will be tracked here in real-time with Captain updates.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return _buildLostItemCard(context, item);
                    },
                  ),
      ),
    );
  }

  String _formatCaptainDisplay(LostItemModel item) {
    final rawName = (item.driverName ?? '').trim();
    final hasRealName = rawName.isNotEmpty && rawName.toLowerCase() != 'captain';
    if (!hasRealName) return 'Your Captain';
    return rawName.toLowerCase().startsWith('captain ') ? rawName : 'Captain $rawName';
  }

  String? _formatVehiclePlate(LostItemModel item) {
    final raw = (item.vehiclePlate ?? '').trim();
    if (raw.isEmpty || raw.toLowerCase() == 'vehicle' || raw.toLowerCase() == 'unknown') {
      return null;
    }
    return raw.toUpperCase();
  }

  Widget _buildLostItemCard(BuildContext context, LostItemModel item) {
    final status = item.status;
    final captainLabel = _formatCaptainDisplay(item);
    final vehiclePlate = _formatVehiclePlate(item);
    final hasCaptainPhone = item.driverPhone != null && item.driverPhone!.trim().isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: item.isDriverFound ? const Color(0xFF86EFAC) : Colors.grey.shade200,
          width: item.isDriverFound ? 1.4 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Header Banner: Category + Timestamp + Status Pill (overflow-safe)
          Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            decoration: BoxDecoration(
              color: status.backgroundColor.withValues(alpha: 0.55),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(17)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(item.category.emoji, style: const TextStyle(fontSize: 21)),
                ),
                const Gap(10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.category.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (item.reportedAt != null) ...[
                        const Gap(2),
                        Text(
                          _formatDate(item.reportedAt),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ],
                  ),
                ),
                const Gap(8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: status.color.withValues(alpha: 0.35)),
                  ),
                  child: Text(
                    status.label.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: status.color,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 2. Description
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'REPORTED ITEM DETAILS',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const Gap(4),
                      Text(
                        item.description,
                        style: const TextStyle(fontSize: 13.5, color: AppColors.textPrimary, height: 1.35),
                      ),
                    ],
                  ),
                ),
                const Gap(12),

                // 3. Trip & Captain details
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.person_pin_rounded, size: 16, color: AppColors.primary),
                    ),
                    const Gap(8),
                    Expanded(
                      child: Text(
                        captainLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                      ),
                    ),
                    if (vehiclePlate != null) ...[
                      const Gap(8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: Text(
                          vehiclePlate,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),

                if (item.pickupAddress != null || item.dropoffAddress != null) ...[
                  const Gap(10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(Icons.route_rounded, size: 15, color: AppColors.textSecondary),
                      ),
                      const Gap(8),
                      Expanded(
                        child: Text(
                          '${item.pickupAddress ?? "Pickup"} → ${item.dropoffAddress ?? "Destination"}',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.3),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
                const Gap(12),

                // 4. Progress Timeline
                _buildTimeline(item),
                const Gap(12),

                // 5. Captain's Note Card (when Captain responds)
                if (item.driverNote != null && item.driverNote!.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: item.isDriverFound ? const Color(0xFFECFDF5) : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: item.isDriverFound ? const Color(0xFF86EFAC) : Colors.red.shade200,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              item.isDriverFound ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                              size: 16,
                              color: item.isDriverFound ? const Color(0xFF15803D) : Colors.red.shade700,
                            ),
                            const Gap(6),
                            Expanded(
                              child: Text(
                                item.isDriverFound ? 'Captain Found Your Item!' : 'Captain Update',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: item.isDriverFound ? const Color(0xFF15803D) : Colors.red.shade900,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Gap(6),
                        Text(
                          item.driverNote!,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: item.isDriverFound ? const Color(0xFF166534) : Colors.red.shade800,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Gap(12),
                ],

                // 6. Action Buttons based on status
                if (item.isReturned || item.isClosed) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                    decoration: BoxDecoration(
                      color: Colors.teal.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.teal.shade200),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.verified_rounded, size: 17, color: Colors.teal.shade700),
                        const Gap(6),
                        Flexible(
                          child: Text(
                            'Item Returned • Handover Closed',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: Colors.teal.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Gap(8),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 42,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              disabledBackgroundColor: Colors.grey.shade200,
                              disabledForegroundColor: Colors.grey.shade500,
                              elevation: 0,
                              minimumSize: Size.zero,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            icon: const Icon(Icons.call_rounded, size: 15),
                            label: const Text(
                              'Call Captain',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                            onPressed: null,
                          ),
                        ),
                      ),
                      const Gap(8),
                      Expanded(
                        child: SizedBox(
                          height: 42,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              disabledBackgroundColor: Colors.grey.shade200,
                              disabledForegroundColor: Colors.grey.shade500,
                              elevation: 0,
                              minimumSize: Size.zero,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            icon: const Icon(Icons.verified_rounded, size: 15),
                            label: const Text(
                              'Item Received',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                            onPressed: null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else if (item.isHandoverPending) ...[
                  if (hasCaptainPhone) ...[
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: Size.zero,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.call_rounded, size: 18),
                        label: Text(
                          'Call Captain (${item.driverPhone})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                        ),
                        onPressed: () => _callCaptain(context, item.driverPhone!),
                      ),
                    ),
                    const Gap(8),
                  ] else ...[
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: Size.zero,
                          side: const BorderSide(color: Color(0xFF16A34A)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.support_agent_rounded, size: 18, color: Color(0xFF16A34A)),
                        label: const Text(
                          'Contact Support to Coordinate Return',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Color(0xFF16A34A), fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CreateTicketScreen(rideId: item.rideId),
                            ),
                          );
                        },
                      ),
                    ),
                    const Gap(8),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: Size.zero,
                        foregroundColor: Colors.teal.shade700,
                        backgroundColor: Colors.teal.shade50.withValues(alpha: 0.6),
                        side: BorderSide(color: Colors.teal.shade300),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.verified_rounded, size: 18),
                      label: const Text(
                        'Mark Item as Received',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      onPressed: ref.watch(lostItemProvider).isSubmitting
                          ? null
                          : () => _confirmItemReceived(context, item),
                    ),
                  ),
                  const Gap(6),
                  const Text(
                    'Call your Captain to collect your item, then tap "Mark Item as Received" to close handover.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ] else if (item.isDriverNotFound) ...[
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: Size.zero,
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.support_agent, size: 18, color: AppColors.primary),
                      label: const Text(
                        'Contact Support Team',
                        style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CreateTicketScreen(rideId: item.rideId),
                          ),
                        );
                      },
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

  Widget _buildTimeline(LostItemModel item) {
    final isStep1Done = true; // Reported
    final isStep2Done = item.status != LostItemStatus.reported; // Captain inspecting/responded
    final isStep3Done = item.isDriverFound || item.isDriverNotFound || item.isReturned || item.isClosed;
    final isStep4Done = item.isReturned || item.isClosed;

    final step3Label = item.isDriverNotFound ? 'Not Found' : 'Found';
    final step3Color = item.isDriverNotFound ? Colors.red : const Color(0xFF16A34A);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildTimelineNode('Reported', isDone: isStep1Done, isActive: item.isReported),
          _buildTimelineConnector(isDone: isStep2Done),
          _buildTimelineNode('Inspecting', isDone: isStep2Done, isActive: item.isReported),
          _buildTimelineConnector(isDone: isStep3Done),
          _buildTimelineNode(
            step3Label,
            isDone: isStep3Done,
            isActive: item.isDriverFound || item.isDriverNotFound,
            activeColor: step3Color,
          ),
          _buildTimelineConnector(isDone: isStep4Done),
          _buildTimelineNode('Returned', isDone: isStep4Done, isActive: item.isReturned),
        ],
      ),
    );
  }

  Widget _buildTimelineNode(
    String label, {
    required bool isDone,
    required bool isActive,
    Color activeColor = AppColors.primary,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: isDone ? activeColor : Colors.grey.shade300,
            shape: BoxShape.circle,
          ),
          child: Icon(
            isDone ? Icons.check : Icons.circle,
            color: Colors.white,
            size: 12,
          ),
        ),
        const Gap(4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: isActive || isDone ? FontWeight.bold : FontWeight.normal,
            color: isDone ? AppColors.textPrimary : Colors.grey.shade500,
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineConnector({required bool isDone}) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 14),
        color: isDone ? AppColors.primary : Colors.grey.shade300,
      ),
    );
  }
}
