import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/app_snackbar.dart';
import '../../data/models/support_model.dart';
import '../../data/repositories/ride_repository.dart';
import '../../providers/support_provider.dart';

class TicketDetailScreen extends ConsumerStatefulWidget {
  final String ticketId;

  const TicketDetailScreen({super.key, required this.ticketId});

  @override
  ConsumerState<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends ConsumerState<TicketDetailScreen> {
  final _replyController = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  Color _getStatusColor(String status) {
    final s = status.toLowerCase();
    if (s == 'resolved' || s == 'closed') return Colors.green;
    if (s == 'in_progress' || s == 'processing') return Colors.blue;
    return Colors.amber.shade800;
  }

  @override
  Widget build(BuildContext context) {
    final ticketAsync = ref.watch(ticketDetailProvider(widget.ticketId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Ticket #${widget.ticketId}',
          style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 16),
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
            onPressed: () => ref.invalidate(ticketDetailProvider(widget.ticketId)),
          ),
        ],
      ),
      body: ticketAsync.when(
        data: (ticket) => _buildDetailContent(context, ticket),
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: AppColors.error, size: 50),
                const Gap(12),
                Text('Error loading ticket: $err', textAlign: TextAlign.center),
                const Gap(16),
                ElevatedButton(
                  onPressed: () => ref.invalidate(ticketDetailProvider(widget.ticketId)),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailContent(BuildContext context, SupportTicketModel ticket) {
    final statusColor = _getStatusColor(ticket.status);

    return Column(
      children: [
        // Ticket Header Banner
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      ticket.subject,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      ticket.statusText.toUpperCase(),
                      style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const Gap(6),
              Text(
                'Category: ${ticket.categoryName} ${ticket.rideId != null ? "• Ride: ${ticket.rideId}" : ""}',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),

        // Message History Thread
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: ticket.messages.length,
            itemBuilder: (context, index) {
              final msg = ticket.messages[index];
              final isRider = msg.sender.toLowerCase() == 'rider';

              return Align(
                alignment: isRider ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isRider ? AppColors.primary : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: isRider ? null : Border.all(color: Colors.grey.shade200),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 4, offset: const Offset(0, 2))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isRider ? 'You' : (msg.sender.toLowerCase() == 'system' ? 'System Notification' : 'Support Executive'),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                          color: isRider ? Colors.white70 : AppColors.primary,
                        ),
                      ),
                      const Gap(4),
                      Text(
                        msg.message,
                        style: TextStyle(color: isRider ? Colors.white : AppColors.textPrimary, fontSize: 14),
                      ),
                      if (msg.createdAt.isNotEmpty) ...[
                        const Gap(6),
                        Text(
                          msg.createdAt,
                          style: TextStyle(color: isRider ? Colors.white60 : AppColors.textSecondary, fontSize: 10),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Bottom Reply Bar (SafeArea prevents overlap with Android system nav bar)
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, -2))],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _replyController,
                    decoration: const InputDecoration(
                      hintText: 'Type your reply...',
                      hintStyle: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                ),
                IconButton(
                  icon: _isSending
                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.send_rounded, color: AppColors.primary),
                  onPressed: _isSending
                      ? null
                      : () async {
                          final text = _replyController.text.trim();
                          if (text.isEmpty) return;

                          setState(() => _isSending = true);
                          final repo = ref.read(rideRepositoryProvider);

                          final response = await repo.replySupportTicket(ticket.id, text);

                          if (context.mounted) {
                            setState(() => _isSending = false);
                            if (response.isSuccess) {
                              _replyController.clear();
                              ref.invalidate(ticketDetailProvider(widget.ticketId));
                            } else {
                              AppSnackBar.showError(context, title: 'Reply Failed', message: response.message ?? 'Could not send reply.');
                            }
                          }
                        },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
