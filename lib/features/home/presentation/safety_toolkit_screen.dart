import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/app_snackbar.dart';
import '../data/models/emergency_contact_model.dart';
import '../providers/emergency_provider.dart';

class SafetyToolkitScreen extends ConsumerStatefulWidget {
  const SafetyToolkitScreen({super.key});

  @override
  ConsumerState<SafetyToolkitScreen> createState() =>
      _SafetyToolkitScreenState();
}

class _SafetyToolkitScreenState extends ConsumerState<SafetyToolkitScreen> {
  static const List<String> _relations = [
    'Parent',
    'Spouse',
    'Sibling',
    'Friend',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(emergencyProvider.notifier).loadContacts();
    });
  }

  Future<void> _makePhoneCall(String number) async {
    final uri = Uri.parse('tel:$number');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      if (mounted) {
        AppSnackBar.showError(
          context,
          title: 'Dialer Error',
          message: 'Unable to launch phone dialer for $number.',
        );
      }
    }
  }

  void _showAddEditModal({EmergencyContactModel? existing}) {
    final isEditing = existing != null;
    final nameController = TextEditingController(text: existing?.name ?? '');
    final phoneController = TextEditingController(text: existing?.phone ?? '');
    String selectedRelation = existing?.relation ?? 'Other';
    if (!_relations.contains(selectedRelation)) {
      selectedRelation = 'Other';
    }
    bool shareAutomatically = existing?.shareRideAutomatically ?? false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final emergencyState = ref.watch(emergencyProvider);

            return Container(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Drag handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const Gap(16),

                  // Title
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isEditing
                            ? 'Edit Emergency Contact'
                            : 'Add Emergency Contact',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.close,
                          color: AppColors.textSecondary,
                        ),
                        onPressed: () => Navigator.pop(modalContext),
                      ),
                    ],
                  ),
                  const Gap(16),

                  // Name Field
                  const Text(
                    'Full Name',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Gap(6),
                  TextField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      hintText: 'e.g. John Doe',
                      prefixIcon: const Icon(
                        Icons.person_outline,
                        color: AppColors.textSecondary,
                      ),
                      filled: true,
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                  ),
                  const Gap(16),

                  // Phone Field
                  const Text(
                    'Mobile Number (10 digits)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Gap(6),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    decoration: InputDecoration(
                      hintText: '9876543210',
                      counterText: '',
                      prefixIcon: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Text('🇮🇳', style: TextStyle(fontSize: 16)),
                            Gap(6),
                            Text(
                              '+91',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Gap(8),
                            VerticalDivider(
                              width: 1,
                              indent: 14,
                              endIndent: 14,
                              color: Colors.grey,
                            ),
                          ],
                        ),
                      ),
                      filled: true,
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                  ),
                  const Gap(16),

                  // Relation Dropdown
                  const Text(
                    'Relationship',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Gap(6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedRelation,
                        isExpanded: true,
                        icon: const Icon(
                          Icons.keyboard_arrow_down,
                          color: AppColors.textSecondary,
                        ),
                        items: _relations.map((relation) {
                          return DropdownMenuItem<String>(
                            value: relation,
                            child: Text(
                              relation,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() {
                              selectedRelation = val;
                            });
                          }
                        },
                      ),
                    ),
                  ),
                  const Gap(16),

                  // Auto Share Ride Switch
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.share_location_outlined,
                          color: Color(0xFF16A34A),
                          size: 24,
                        ),
                        const Gap(12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Auto-Share Ride Live Tracking',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: Color(0xFF15803D),
                                ),
                              ),
                              Gap(2),
                              Text(
                                'Send SMS with live tracking link whenever a trip starts.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF166534),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: shareAutomatically,
                          activeThumbColor: const Color(0xFF16A34A),
                          onChanged: (val) {
                            setModalState(() {
                              shareAutomatically = val;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  const Gap(24),

                  // Save / Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: emergencyState.isSubmitting
                          ? null
                          : () async {
                              final name = nameController.text.trim();
                              final phone = phoneController.text.trim();

                              if (name.isEmpty) {
                                AppSnackBar.showError(
                                  context,
                                  title: 'Invalid Name',
                                  message: 'Please enter a contact name.',
                                );
                                return;
                              }
                              final regex = RegExp(r'^[6-9]\d{9}$');
                              if (!regex.hasMatch(phone)) {
                                AppSnackBar.showError(
                                  context,
                                  title: 'Invalid Number',
                                  message:
                                      'Please enter a valid 10-digit Indian mobile number.',
                                );
                                return;
                              }

                              bool success;
                              if (isEditing) {
                                success = await ref
                                    .read(emergencyProvider.notifier)
                                    .updateContact(
                                      id: existing.id,
                                      name: name,
                                      phone: phone,
                                      relation: selectedRelation,
                                      shareRideAutomatically:
                                          shareAutomatically,
                                    );
                              } else {
                                success = await ref
                                    .read(emergencyProvider.notifier)
                                    .addContact(
                                      name: name,
                                      phone: phone,
                                      relation: selectedRelation,
                                      shareRideAutomatically:
                                          shareAutomatically,
                                    );
                              }

                              if (!modalContext.mounted) return;

                              if (success) {
                                Navigator.pop(modalContext);
                                if (mounted) {
                                  AppSnackBar.showSuccess(
                                    context,
                                    title: 'Success',
                                    message: isEditing
                                        ? 'Contact updated successfully.'
                                        : 'Emergency contact added successfully.',
                                  );
                                }
                              } else {
                                final err = ref
                                    .read(emergencyProvider)
                                    .errorMessage;
                                if (mounted && err != null) {
                                  AppSnackBar.showError(
                                    context,
                                    title: 'Error',
                                    message: err,
                                  );
                                }
                              }
                            },
                      child: emergencyState.isSubmitting
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              isEditing
                                  ? 'Save Changes'
                                  : 'Add Emergency Contact',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _confirmDeleteContact(EmergencyContactModel contact) {
    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Row(
            children: const [
              Icon(Icons.delete_outline, color: AppColors.error),
              Gap(10),
              Text(
                'Remove Contact?',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
              ),
            ],
          ),
          content: Text(
            'Are you sure you want to remove "${contact.name}" (${contact.formattedPhone}) from your emergency contacts?',
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
                minimumSize: Size.zero,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () async {
                Navigator.pop(dialogCtx);
                final success = await ref
                    .read(emergencyProvider.notifier)
                    .deleteContact(contact.id);
                if (mounted && success) {
                  AppSnackBar.showSuccess(
                    context,
                    title: 'Deleted',
                    message: 'Emergency contact removed.',
                  );
                }
              },
              child: const Text(
                'Remove',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final emergencyState = ref.watch(emergencyProvider);
    final contacts = emergencyState.contacts;
    final isLimitReached = contacts.length >= emergencyState.maxAllowed;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Safety Toolkit & SOS',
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
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.read(emergencyProvider.notifier).loadContacts(),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Top Hero Safety Banner
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.secondary, Color(0xFF1B498F)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.secondary.withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.shield_outlined,
                        size: 36,
                        color: Colors.white,
                      ),
                    ),
                    const Gap(16),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your Safety is Our Top Priority',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Gap(6),
                          Text(
                            'Add up to 5 emergency contacts. In an emergency, our 24x7 Control Room & your contacts are notified instantly.',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Gap(20),

              // Emergency Calling Row (National 112 & Ridonova Safety Helpline)
              Row(
                children: [
                  // Call 112 Button
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade600,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.local_police,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                              const Gap(8),
                              const Text(
                                'Police (112)',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const Gap(8),
                          const Text(
                            'National Emergency',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const Gap(10),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red.shade600,
                                foregroundColor: Colors.white,
                                minimumSize: Size.zero,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(Icons.call, size: 16),
                              label: const Text(
                                'Call 112',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              onPressed: () => _makePhoneCall('112'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Gap(12),

                  // Call Ridonova Safety Helpline
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade600,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.support_agent,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                              const Gap(8),
                              const Text(
                                'Safety Helpline',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const Gap(8),
                          const Text(
                            '24x7 Control Desk',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const Gap(10),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue.shade700,
                                foregroundColor: Colors.white,
                                minimumSize: Size.zero,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(Icons.headset_mic, size: 16),
                              label: const Text(
                                'Call Safety',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              onPressed: () => _makePhoneCall('1800123456'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const Gap(24),

              // Section Header: Emergency Contacts with Counter & Add Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Emergency Contacts',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Gap(2),
                      Text(
                        '${contacts.length} / ${emergencyState.maxAllowed} Contacts Added',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isLimitReached
                              ? Colors.orange.shade800
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isLimitReached
                          ? Colors.grey.shade300
                          : AppColors.primary,
                      foregroundColor: isLimitReached
                          ? Colors.grey.shade600
                          : Colors.white,
                      elevation: isLimitReached ? 0 : 1,
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: Icon(
                      isLimitReached ? Icons.block : Icons.add,
                      size: 18,
                    ),
                    label: Text(
                      isLimitReached ? 'Limit Reached' : 'Add Contact',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                      ),
                    ),
                    onPressed: isLimitReached
                        ? () {
                            AppSnackBar.showAlert(
                              context,
                              title: 'Maximum Limit Reached',
                              message:
                                  'You have added ${emergencyState.maxAllowed} of ${emergencyState.maxAllowed} emergency contacts.',
                            );
                          }
                        : () => _showAddEditModal(),
                  ),
                ],
              ),
              const Gap(14),

              // Contacts List or Empty State
              if (emergencyState.isLoading && contacts.isEmpty) ...[
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: CircularProgressIndicator(),
                  ),
                ),
              ] else if (contacts.isEmpty) ...[
                // Empty state card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.people_alt_outlined,
                          size: 36,
                          color: Colors.orange.shade700,
                        ),
                      ),
                      const Gap(12),
                      const Text(
                        'No Emergency Contacts Yet',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Gap(6),
                      const Text(
                        'Add trusted family or friends so they can receive your live location and SOS alerts automatically.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const Gap(16),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          minimumSize: Size.zero,
                          side: const BorderSide(
                            color: AppColors.primary,
                            width: 1.2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text(
                          'Add First Contact',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        onPressed: () => _showAddEditModal(),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                for (final contact in contacts) ...[
                  _EmergencyContactCard(
                    contact: contact,
                    onEdit: () => _showAddEditModal(existing: contact),
                    onDelete: () => _confirmDeleteContact(contact),
                    onCall: () => _makePhoneCall(contact.phone),
                  ),
                  const Gap(10),
                ],
              ],
              const Gap(24),

              // Educational Guidelines: Pre-Ride Precautions
              const Text(
                'Pre-Ride Precautions (Before Boarding)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const Gap(12),

              const _SafetyGuideCard(
                icon: Icons.fact_check_outlined,
                iconColor: Colors.blue,
                title: '1. Verify Vehicle & Driver Details',
                description:
                    'Always match the vehicle license plate number, vehicle make, color, and driver photo in the app before boarding.',
              ),
              const Gap(12),

              const _SafetyGuideCard(
                icon: Icons.pin_outlined,
                iconColor: Colors.orange,
                title: '2. Share Ride PIN / OTP',
                description:
                    'Share the 4-digit START OTP only in person when you meet the driver. Never share OTPs over the phone.',
              ),
              const Gap(12),

              const _SafetyGuideCard(
                icon: Icons.person_search_outlined,
                iconColor: Colors.purple,
                title: '3. Ask "Who are you picking up?"',
                description:
                    'Before getting in, ask the driver to confirm your name to ensure you are entering the correct booked vehicle.',
              ),
              const Gap(24),

              // Educational Guidelines: In-Ride Safety Measures
              const Text(
                'In-Ride Safety Measures (During Trip)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const Gap(12),

              const _SafetyGuideCard(
                icon: Icons.share_location_outlined,
                iconColor: Colors.green,
                title: '4. Share Live Trip Status',
                description:
                    'Use the "Share Ride" option during an active trip to share real-time GPS tracking and driver details with loved ones.',
              ),
              const Gap(12),

              const _SafetyGuideCard(
                icon: Icons.emergency_share_outlined,
                iconColor: Colors.red,
                title: '5. Trigger SOS in Emergencies',
                description:
                    'Tap the Red SOS button on your active ride screen if you feel unsafe. This sends your exact location to police and emergency contacts.',
              ),
              const Gap(12),

              const _SafetyGuideCard(
                icon: Icons.map_outlined,
                iconColor: Colors.amber,
                title: '6. Track Route Detours',
                description:
                    'Follow the route on the live map. If the driver takes an unexpected detour, inquire or contact support immediately.',
              ),
              const Gap(24),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmergencyContactCard extends StatelessWidget {
  final EmergencyContactModel contact;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onCall;

  const _EmergencyContactCard({
    required this.contact,
    required this.onEdit,
    required this.onDelete,
    required this.onCall,
  });

  Color _getRelationColor(String relation) {
    switch (relation.toLowerCase()) {
      case 'parent':
        return Colors.blue;
      case 'spouse':
        return Colors.pink;
      case 'sibling':
        return Colors.purple;
      case 'friend':
        return Colors.teal;
      default:
        return Colors.indigo;
    }
  }

  @override
  Widget build(BuildContext context) {
    final relationColor = _getRelationColor(contact.relation);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Avatar Initial
          CircleAvatar(
            radius: 22,
            backgroundColor: relationColor.withValues(alpha: 0.12),
            child: Text(
              contact.name.isNotEmpty ? contact.name[0].toUpperCase() : 'C',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: relationColor,
              ),
            ),
          ),
          const Gap(12),

          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        contact.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Gap(8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: relationColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        contact.relation,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: relationColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const Gap(3),
                Text(
                  contact.formattedPhone,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (contact.shareRideAutomatically) ...[
                  const Gap(4),
                  Row(
                    children: const [
                      Icon(
                        Icons.check_circle,
                        size: 12,
                        color: Color(0xFF16A34A),
                      ),
                      Gap(4),
                      Text(
                        'Auto-shares ride tracking',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: Color(0xFF16A34A),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // Quick Action Icons
          IconButton(
            icon: const Icon(
              Icons.call_outlined,
              color: Color(0xFF16A34A),
              size: 20,
            ),
            tooltip: 'Call contact',
            onPressed: onCall,
          ),
          IconButton(
            icon: const Icon(
              Icons.edit_outlined,
              color: AppColors.textSecondary,
              size: 19,
            ),
            tooltip: 'Edit contact',
            onPressed: onEdit,
          ),
          IconButton(
            icon: const Icon(
              Icons.delete_outline,
              color: AppColors.error,
              size: 20,
            ),
            tooltip: 'Delete contact',
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _SafetyGuideCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String description;

  const _SafetyGuideCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const Gap(14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Gap(4),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
