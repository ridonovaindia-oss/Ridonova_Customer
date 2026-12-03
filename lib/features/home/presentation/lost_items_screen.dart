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

  Widget _buildLostItemCard(BuildContext context, LostItemModel item) {
    final status = item.status;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Header: Category + Status Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(item.category.emoji, style: const TextStyle(fontSize: 20)),
                  ),
                  const Gap(10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.category.label,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                      ),
                      if (item.reportedAt != null)
                        Text(
                          _formatDate(item.reportedAt),
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: status.backgroundColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  status.label.toUpperCase(),
                  style: TextStyle(
                    color: status.color,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ],
          ),
          const Gap(12),

          // 2. Description
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Text(
              item.description,
              style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, height: 1.35),
            ),
          ),
          const Gap(12),

          // 3. Trip & Captain details
          if (item.driverName != null && item.driverName!.isNotEmpty) ...[
            Row(
              children: [
                const Icon(Icons.drive_eta_outlined, size: 16, color: AppColors.textSecondary),
                const Gap(6),
                Expanded(
                  child: Text(
                    'Captain ${item.driverName} ${item.vehiclePlate != null ? "(${item.vehiclePlate})" : ""}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                ),
              ],
            ),
            const Gap(8),
          ],

          if (item.pickupAddress != null || item.dropoffAddress != null) ...[
            Row(
              children: [
                const Icon(Icons.navigation_outlined, size: 14, color: AppColors.textSecondary),
                const Gap(6),
                Expanded(
                  child: Text(
                    '${item.pickupAddress ?? "Pickup"} ➔ ${item.dropoffAddress ?? "Destination"}',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const Gap(12),
          ],

          // 4. Progress Timeline
          _buildTimeline(item),
          const Gap(12),

          // 5. Captain's Note Card (when Captain responds)
          if (item.driverNote != null && item.driverNote!.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: item.isDriverFound ? const Color(0xFFDCFCE7) : Colors.red.shade50,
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
                        item.isDriverFound ? Icons.check_circle : Icons.error_outline,
                        size: 16,
                        color: item.isDriverFound ? const Color(0xFF15803D) : Colors.red.shade700,
                      ),
                      const Gap(6),
                      Text(
                        item.isDriverFound ? 'Captain Found Your Item!' : 'Captain Update',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: item.isDriverFound ? const Color(0xFF15803D) : Colors.red.shade900,
                        ),
                      ),
                    ],
                  ),
                  const Gap(6),
                  Text(
                    item.driverNote!,
                    style: TextStyle(
                      fontSize: 12,
                      color: item.isDriverFound ? const Color(0xFF166534) : Colors.red.shade800,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const Gap(12),
          ],

          // 6. Action Buttons based on status
          if (item.isDriverFound) ...[
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A),
                  foregroundColor: Colors.white,
                  minimumSize: Size.zero,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.call, size: 16),
                label: Text(
                  item.driverPhone != null && item.driverPhone!.isNotEmpty
                      ? 'Call Captain (${item.driverPhone})'
                      : 'Call Captain to Coordinate Return',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                onPressed: (item.driverPhone != null && item.driverPhone!.isNotEmpty)
                    ? () => _callCaptain(context, item.driverPhone!)
                    : null,
              ),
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
