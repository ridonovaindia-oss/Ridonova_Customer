import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/app_snackbar.dart';
import '../../data/models/support_model.dart';
import '../../data/repositories/ride_repository.dart';
import '../../providers/support_provider.dart';

class CreateTicketScreen extends ConsumerStatefulWidget {
  final SupportCategoryModel? category;
  final String? rideId;

  const CreateTicketScreen({super.key, this.category, this.rideId});

  @override
  ConsumerState<CreateTicketScreen> createState() => _CreateTicketScreenState();
}

class _CreateTicketScreenState extends ConsumerState<CreateTicketScreen> {
  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _rideIdController = TextEditingController();

  SupportCategoryModel? _selectedCategory;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.category;
    if (widget.rideId != null) {
      _rideIdController.text = widget.rideId!;
    }
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    _rideIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(supportCategoriesProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Report Issue',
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
      body: categoriesAsync.when(
        data: (response) => _buildForm(context, response.categories),
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (err, _) => Center(child: Text('Error loading categories: $err')),
      ),
    );
  }

  Widget _buildForm(BuildContext context, List<SupportCategoryModel> categories) {
    if (_selectedCategory == null && categories.isNotEmpty) {
      _selectedCategory = categories.first;
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Category Dropdown
        const Text(
          'Select Issue Category',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
        ),
        const Gap(8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<SupportCategoryModel>(
              value: categories.where((c) => c.id == _selectedCategory?.id).firstOrNull ?? categories.firstOrNull,
              isExpanded: true,
              items: categories.map((cat) {
                return DropdownMenuItem<SupportCategoryModel>(
                  value: cat,
                  child: Text(cat.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedCategory = val);
              },
            ),
          ),
        ),
        const Gap(16),

        // Optional Ride ID Input
        const Text(
          'Ride / Trip ID (Optional)',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
        ),
        const Gap(8),
        TextField(
          controller: _rideIdController,
          decoration: InputDecoration(
            hintText: 'e.g. RIDE-89412',
            hintStyle: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
        const Gap(16),

        // Subject Input
        const Text(
          'Issue Subject',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
        ),
        const Gap(8),
        TextField(
          controller: _subjectController,
          decoration: InputDecoration(
            hintText: 'Brief summary of the problem',
            hintStyle: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
        const Gap(16),

        // Description Input
        const Text(
          'Detailed Description',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
        ),
        const Gap(8),
        TextField(
          controller: _descriptionController,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: 'Describe what happened in detail...',
            hintStyle: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            contentPadding: const EdgeInsets.all(14),
          ),
        ),
        const Gap(24),

        // Submit Button
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: _isSubmitting
                ? null
                : () async {
                    final subject = _subjectController.text.trim();
                    final desc = _descriptionController.text.trim();

                    if (subject.isEmpty || desc.isEmpty) {
                      AppSnackBar.showError(context, title: 'Input Required', message: 'Please enter both subject and description.');
                      return;
                    }

                    setState(() => _isSubmitting = true);
                    final repo = ref.read(rideRepositoryProvider);

                    final response = await repo.createSupportTicket(
                      categoryId: _selectedCategory?.id ?? 'other',
                      rideId: _rideIdController.text.trim(),
                      subject: subject,
                      description: desc,
                    );

                    if (context.mounted) {
                      setState(() => _isSubmitting = false);
                      if (response.isSuccess && response.data != null) {
                        AppSnackBar.showSuccess(
                          context,
                          title: 'Ticket Raised',
                          message: 'Support Ticket #${response.data!.ticketId} created successfully.',
                        );
                        ref.invalidate(supportTicketsProvider);
                        Navigator.pop(context);
                      } else {
                        AppSnackBar.showError(context, title: 'Failed to Submit', message: response.message ?? 'Error creating support ticket.');
                      }
                    }
                  },
            child: _isSubmitting
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Text(
                    'Submit Ticket',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
          ),
        ),
      ],
    );
  }
}
