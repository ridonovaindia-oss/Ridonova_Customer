import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/app_snackbar.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/models/lost_item_model.dart';
import '../providers/lost_item_provider.dart';
import 'lost_items_screen.dart';

class ReportLostItemScreen extends ConsumerStatefulWidget {
  final String rideId;
  final String? pickupAddress;
  final String? dropAddress;
  final String? driverName;
  final String? vehiclePlate;
  final String? createdAt;

  const ReportLostItemScreen({
    super.key,
    required this.rideId,
    this.pickupAddress,
    this.dropAddress,
    this.driverName,
    this.vehiclePlate,
    this.createdAt,
  });

  @override
  ConsumerState<ReportLostItemScreen> createState() => _ReportLostItemScreenState();
}

class _ReportLostItemScreenState extends ConsumerState<ReportLostItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _contactPhoneController = TextEditingController();

  LostItemCategory _selectedCategory = LostItemCategory.phone;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    if (user?.phone != null && user!.phone.isNotEmpty) {
      _contactPhoneController.text = user.phone;
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _contactPhoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lostItemState = ref.watch(lostItemProvider);
    final isSubmitting = lostItemState.isSubmitting;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Report Lost Item',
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
            icon: const Icon(Icons.inventory_2_outlined, color: AppColors.primary),
            tooltip: 'My Lost Items',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LostItemsScreen()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Trip Summary Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Ride #${widget.rideId}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                        if (widget.vehiclePlate != null && widget.vehiclePlate!.isNotEmpty) ...[
                          const Gap(8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Text(
                              widget.vehiclePlate!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (widget.driverName != null && widget.driverName!.isNotEmpty) ...[
                      const Gap(10),
                      Row(
                        children: [
                          const Icon(Icons.person_pin, size: 16, color: AppColors.textSecondary),
                          const Gap(6),
                          Expanded(
                            child: Text(
                              'Captain ${widget.driverName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (widget.pickupAddress != null || widget.dropAddress != null) ...[
                      const Gap(12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            children: [
                              const Icon(Icons.circle, size: 8, color: Colors.green),
                              Container(width: 1.5, height: 20, color: Colors.grey.shade300),
                              const Icon(Icons.location_on, size: 12, color: AppColors.error),
                            ],
                          ),
                          const Gap(10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (widget.pickupAddress != null)
                                  Text(
                                    widget.pickupAddress!,
                                    style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                const Gap(12),
                                if (widget.dropAddress != null)
                                  Text(
                                    widget.dropAddress!,
                                    style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const Gap(20),

              // 2. Category Selector
              const Text(
                'What item did you leave behind?',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const Gap(10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: LostItemCategory.values.map((cat) {
                  final isSelected = _selectedCategory == cat;
                  return ChoiceChip(
                    avatar: Text(cat.emoji, style: const TextStyle(fontSize: 16)),
                    label: Text(cat.label),
                    selected: isSelected,
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedCategory = cat);
                      }
                    },
                  );
                }).toList(),
              ),
              const Gap(20),

              // 3. Item Description
              const Text(
                'Item Description *',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const Gap(8),
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'e.g. Black iPhone 13 with clear silicone case left on the rear right seat near the door.',
                  hintStyle: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  fillColor: Colors.white,
                  filled: true,
                  contentPadding: const EdgeInsets.all(14),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please describe the lost item';
                  }
                  if (val.trim().length < 5) {
                    return 'Description must be at least 5 characters';
                  }
                  return null;
                },
              ),
              const Gap(18),

              // 4. Contact Phone
              const Text(
                'Contact Phone Number (Optional)',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const Gap(4),
              const Text(
                'Number where the Captain can reach you if the item is found.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const Gap(8),
              TextFormField(
                controller: _contactPhoneController,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                decoration: InputDecoration(
                  prefixText: '+91 ',
                  prefixStyle: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  hintText: '9876543210',
                  hintStyle: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  fillColor: Colors.white,
                  filled: true,
                  counterText: '',
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                validator: (val) {
                  if (val != null && val.trim().isNotEmpty && val.trim().length != 10) {
                    return 'Please enter a valid 10-digit mobile number';
                  }
                  return null;
                },
              ),
              const Gap(16),

              // 5. Notice Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue.shade700, size: 20),
                    const Gap(10),
                    Expanded(
                      child: Text(
                        'Your report will immediately alert Captain ${widget.driverName ?? "Driver"} to check the vehicle. You will receive real-time updates right here.',
                        style: TextStyle(fontSize: 12.5, color: Colors.blue.shade900, height: 1.3),
                      ),
                    ),
                  ],
                ),
              ),
              const Gap(24),

              // 6. Submit Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: Size.zero,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: isSubmitting
                      ? const SizedBox.shrink()
                      : const Icon(Icons.send_rounded, size: 18),
                  label: isSubmitting
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text(
                          'Submit Lost Item Report',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          if (!_formKey.currentState!.validate()) {
                            return;
                          }

                          final success = await ref.read(lostItemProvider.notifier).reportLostItem(
                                rideId: widget.rideId,
                                description: _descriptionController.text.trim(),
                                category: _selectedCategory.apiValue,
                                contactPhone: _contactPhoneController.text.trim(),
                              );

                          if (!context.mounted) return;

                          if (success) {
                            AppSnackBar.showSuccess(
                              context,
                              title: 'Report Submitted! 🚨',
                              message: 'Captain has been alerted. Tracking updates will appear here.',
                            );
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(builder: (_) => const LostItemsScreen()),
                            );
                          } else {
                            final err = ref.read(lostItemProvider).errorMessage;
                            AppSnackBar.showError(
                              context,
                              title: 'Report Failed',
                              message: err ?? 'Could not submit report. Please try again.',
                            );
                          }
                        },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
