import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/app_snackbar.dart';
import '../../data/models/ride_models.dart';
import '../../providers/ride_provider.dart';

class BookForSomeoneElseSheet extends ConsumerStatefulWidget {
  const BookForSomeoneElseSheet({super.key});

  static Future<void> show(BuildContext context) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: const BookForSomeoneElseSheet(),
      ),
    );
  }

  @override
  ConsumerState<BookForSomeoneElseSheet> createState() => _BookForSomeoneElseSheetState();
}

class _BookForSomeoneElseSheetState extends ConsumerState<BookForSomeoneElseSheet> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  String _selectedRelation = 'Friend';
  bool _isForSomeoneElse = true;
  bool _savePassenger = false;

  final List<String> _relations = ['Friend', 'Family', 'Mom', 'Dad', 'Work', 'Other'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(rideProvider.notifier).fetchSavedPassengers();
    });

    final state = ref.read(rideProvider);
    _isForSomeoneElse = state.isBookingForSomeoneElse;
    if (state.passengerName != null) _nameController.text = state.passengerName!;
    if (state.passengerPhone != null) _phoneController.text = state.passengerPhone!;
    if (state.passengerRelation != null) _selectedRelation = state.passengerRelation!;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _applyPassengerDetails() {
    if (_isForSomeoneElse) {
      final name = _nameController.text.trim();
      final phone = _phoneController.text.trim();

      if (name.isEmpty) {
        AppSnackBar.showError(context, title: 'Missing Name', message: 'Please enter passenger name.');
        return;
      }
      if (phone.length < 10) {
        AppSnackBar.showError(context, title: 'Invalid Phone', message: 'Please enter a valid 10-digit mobile number.');
        return;
      }

      final formattedPhone = phone.startsWith('+') ? phone : '+91 $phone';

      if (_savePassenger) {
        ref
            .read(rideProvider.notifier)
            .addSavedPassenger(SavedPassengerModel(id: '', name: name, phone: formattedPhone, relation: _selectedRelation));
      }

      ref
          .read(rideProvider.notifier)
          .setBookingForSomeoneElse(isForSomeoneElse: true, name: name, phone: formattedPhone, relation: _selectedRelation);
    } else {
      ref.read(rideProvider.notifier).setBookingForSomeoneElse(isForSomeoneElse: false);
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final rideState = ref.watch(rideProvider);
    final savedPassengers = rideState.savedPassengers;

    return Container(
      padding: const EdgeInsets.all(24),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Choose Passenger',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Gap(16),

              // Myself vs Someone Else Toggle
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(
                        child: Text('👤 Myself', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      selected: !_isForSomeoneElse,
                      selectedColor: AppColors.primary.withValues(alpha: 0.15),
                      side: BorderSide(color: !_isForSomeoneElse ? AppColors.primary : Colors.grey.shade300),
                      onSelected: (selected) {
                        setState(() {
                          _isForSomeoneElse = false;
                        });
                      },
                    ),
                  ),
                  const Gap(12),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(
                        child: Text('👥 Someone Else', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      selected: _isForSomeoneElse,
                      selectedColor: AppColors.primary.withValues(alpha: 0.15),
                      side: BorderSide(color: _isForSomeoneElse ? AppColors.primary : Colors.grey.shade300),
                      onSelected: (selected) {
                        setState(() {
                          _isForSomeoneElse = true;
                        });
                      },
                    ),
                  ),
                ],
              ),
              const Gap(20),

              if (_isForSomeoneElse) ...[
                // Saved Passengers Quick Select
                if (savedPassengers.isNotEmpty) ...[
                  const Text(
                    'Recent / Saved Passengers',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                  ),
                  const Gap(8),
                  SizedBox(
                    height: 48,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: savedPassengers.length,
                      separatorBuilder: (_, __) => const Gap(8),
                      itemBuilder: (context, index) {
                        final item = savedPassengers[index];
                        return ActionChip(
                          avatar: CircleAvatar(
                            backgroundColor: AppColors.primary,
                            child: Text(
                              item.name.isNotEmpty ? item.name[0].toUpperCase() : 'P',
                              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ),
                          label: Text('${item.name} (${item.relation})'),
                          onPressed: () {
                            setState(() {
                              _nameController.text = item.name;
                              _phoneController.text = item.phone.replaceAll('+91', '').trim();
                              _selectedRelation = item.relation;
                            });
                          },
                        );
                      },
                    ),
                  ),
                  const Gap(16),
                ],

                // Passenger Name Input
                TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Passenger Full Name',
                    prefixIcon: const Icon(Icons.person_outline),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const Gap(12),

                // Passenger Phone Input
                TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Passenger Mobile Number',
                    prefixText: '+91 ',
                    prefixIcon: const Icon(Icons.phone_android_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const Gap(12),

                // Passenger Relation Dropdown
                DropdownButtonFormField<String>(
                  value: _relations.contains(_selectedRelation) ? _selectedRelation : _relations.first,
                  decoration: InputDecoration(
                    labelText: 'Relationship with Passenger',
                    prefixIcon: const Icon(Icons.people_outline),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: _relations.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedRelation = val;
                      });
                    }
                  },
                ),
                const Gap(12),

                // Save Passenger Checkbox
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _savePassenger,
                  title: const Text('Save to frequent passengers list', style: TextStyle(fontSize: 13)),
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: AppColors.primary,
                  onChanged: (val) {
                    setState(() {
                      _savePassenger = val ?? false;
                    });
                  },
                ),
                const Gap(8),
              ],

              // Confirm Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _applyPassengerDetails,
                  child: Text(
                    _isForSomeoneElse ? 'Confirm Passenger Details' : 'Continue as Myself',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
