import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/app_snackbar.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../data/models/ride_models.dart';
import '../../data/repositories/ride_repository.dart';
import '../../providers/favorite_drivers_provider.dart';
import '../../providers/ride_provider.dart';
import '../../providers/tip_provider.dart';
import '../../providers/wallet_provider.dart';
import 'ride_invoice_bottom_sheet.dart';

class RateCaptainDialog extends ConsumerStatefulWidget {
  final String rideId;
  final String captainName;
  final String? captainPhoto;

  const RateCaptainDialog({
    super.key,
    required this.rideId,
    required this.captainName,
    this.captainPhoto,
  });

  static Future<bool?> show(
    BuildContext context, {
    required String rideId,
    required String captainName,
    String? captainPhoto,
  }) async {
    return await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => RateCaptainDialog(
        rideId: rideId,
        captainName: captainName,
        captainPhoto: captainPhoto,
      ),
    );
  }

  @override
  ConsumerState<RateCaptainDialog> createState() => _RateCaptainDialogState();
}

class _RateCaptainDialogState extends ConsumerState<RateCaptainDialog> {
  double _rating = 5.0;
  final _feedbackController = TextEditingController();
  double _selectedTip = 0.0;
  String _selectedTipMethod = 'wallet';
  bool _isFavorite = true;
  bool _isSubmitting = false;
  bool _hasPopped = false;

  void _safePop(bool result) {
    if (_hasPopped || !mounted) return;
    _hasPopped = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(result);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(walletProvider.notifier).loadWallet(showLoader: false);
    });
  }

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final walletState = ref.watch(walletProvider);
    final user = ref.watch(authProvider).user;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxSheetHeight = MediaQuery.of(context).size.height * 0.9;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // BottomSheet Handle Bar
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  // Captain Photo / Avatar
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                    backgroundImage:
                        (widget.captainPhoto != null &&
                            widget.captainPhoto!.isNotEmpty)
                        ? NetworkImage(widget.captainPhoto!)
                        : null,
                    child:
                        (widget.captainPhoto == null ||
                            widget.captainPhoto!.isEmpty)
                        ? Text(
                            widget.captainName.isNotEmpty
                                ? widget.captainName[0].toUpperCase()
                                : 'C',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          )
                        : null,
                  ),
                  const Gap(12),
                  Text(
                    'How was your ride with ${widget.captainName}?',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Gap(16),

                  // Interactive Star Rating Bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final starVal = index + 1.0;
                      return IconButton(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        constraints: const BoxConstraints(),
                        icon: Icon(
                          starVal <= _rating ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 36,
                        ),
                        onPressed: () {
                          setState(() {
                            _rating = starVal;
                          });
                        },
                      );
                    }),
                  ),
                  const Gap(16),

                  // Feedback TextField
                  TextField(
                    controller: _feedbackController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: 'Add feedback or compliments (optional)',
                      hintStyle: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.all(12),
                    ),
                  ),
                  const Gap(16),

                  // Tip Selection
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Add a Tip for Captain (Optional):',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const Gap(8),
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.spaceEvenly,
                      children: [0.0, 10.0, 20.0, 50.0].map((tip) {
                        final isSelected = _selectedTip == tip;
                        return ChoiceChip(
                          label: Text(
                            tip == 0.0 ? 'No Tip' : '₹${tip.toInt()}',
                          ),
                          selected: isSelected,
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                          onSelected: (selected) {
                            if (selected) {
                              setState(() => _selectedTip = tip);
                            }
                          },
                        );
                      }).toList(),
                    ),
                  ),
                  if (_selectedTip > 0) ...[
                    const Gap(10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Pay ₹${_selectedTip.toInt()} via:',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              ChoiceChip(
                                label: Text(
                                  'Wallet (₹${walletState.balance.toInt()})',
                                ),
                                selected: _selectedTipMethod == 'wallet',
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  fontSize: 11.5,
                                  color: _selectedTipMethod == 'wallet'
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                                onSelected: (selected) {
                                  if (selected)
                                    setState(
                                      () => _selectedTipMethod = 'wallet',
                                    );
                                },
                              ),
                              ChoiceChip(
                                label: const Text('Online UPI'),
                                selected: _selectedTipMethod == 'online',
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  fontSize: 11.5,
                                  color: _selectedTipMethod == 'online'
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                                onSelected: (selected) {
                                  if (selected)
                                    setState(
                                      () => _selectedTipMethod = 'online',
                                    );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                  const Gap(14),
                  const Divider(height: 1),
                  const Gap(8),

                  // "Mark as Favorite Captain" Switch
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeTrackColor: AppColors.primary,
                    secondary: const Icon(
                      Icons.favorite,
                      color: AppColors.error,
                    ),
                    title: Text(
                      'Add ${widget.captainName} to Favorites',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    subtitle: const Text(
                      'Quickly book direct rides with this captain in future',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    value: _isFavorite,
                    onChanged: (val) {
                      setState(() => _isFavorite = val);
                    },
                  ),
                  const Gap(16),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        minimumSize: Size.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _isSubmitting
                          ? null
                          : () async {
                              setState(() => _isSubmitting = true);
                              final repo = ref.read(rideRepositoryProvider);

                              final req = RateRideRequest(
                                rating: _rating,
                                feedback: _feedbackController.text,
                                tipAmount: _selectedTip,
                                isFavorite: _isFavorite,
                              );

                              final response = await repo.rateRide(
                                widget.rideId,
                                req,
                              );

                              if (!context.mounted) return;

                              if (response.isSuccess) {
                                String? tipFeedbackTitle;
                                String? tipFeedbackMsg;
                                bool tipFailed = false;

                                if (_selectedTip > 0) {
                                  final currentWalletBalance = ref
                                      .read(walletProvider)
                                      .balance;
                                  if (_selectedTipMethod == 'wallet') {
                                    if (currentWalletBalance >= _selectedTip) {
                                      final tipRes = await ref
                                          .read(tipProvider.notifier)
                                          .payTipWithWallet(
                                            rideId: widget.rideId,
                                            amount: _selectedTip,
                                          );
                                      if (tipRes.isSuccess) {
                                        tipFeedbackTitle = 'Tip Sent! 🎉';
                                        tipFeedbackMsg =
                                            tipRes.message ??
                                            '₹${_selectedTip.toInt()} tip paid from wallet!';
                                      } else {
                                        tipFailed = true;
                                        tipFeedbackTitle = 'Tip Notice';
                                        tipFeedbackMsg =
                                            tipRes.errorMessage ??
                                            'Could not deduct tip from wallet.';
                                      }
                                    } else {
                                      tipFailed = true;
                                      tipFeedbackTitle = 'Low Balance';
                                      tipFeedbackMsg =
                                          'Wallet balance is ₹${currentWalletBalance.toStringAsFixed(0)}. Tip initiated via Online UPI.';
                                      await ref
                                          .read(tipProvider.notifier)
                                          .payTipWithOnline(
                                            rideId: widget.rideId,
                                            amount: _selectedTip,
                                            userName: user?.fullName ?? '',
                                            userPhone: user?.phone ?? '',
                                            userEmail: user?.email ?? '',
                                          );
                                    }
                                  } else {
                                    await ref
                                        .read(tipProvider.notifier)
                                        .payTipWithOnline(
                                          rideId: widget.rideId,
                                          amount: _selectedTip,
                                          userName: user?.fullName ?? '',
                                          userPhone: user?.phone ?? '',
                                          userEmail: user?.email ?? '',
                                        );
                                  }
                                }

                                if (!context.mounted) return;
                                ref.invalidate(favoriteDriversProvider);
                                ref.invalidate(rideHistoryProvider('complete'));
                                ref.invalidate(rideHistoryProvider('cancel'));
                                final rootNav = Navigator.maybeOf(
                                  context,
                                  rootNavigator: true,
                                );
                                setState(() => _isSubmitting = false);
                                if (!_hasPopped &&
                                    Navigator.of(context).canPop()) {
                                  _hasPopped = true;
                                  Navigator.of(context).pop(true);
                                }
                                if (tipFeedbackMsg != null &&
                                    rootNav != null &&
                                    rootNav.mounted) {
                                  if (tipFailed) {
                                    AppSnackBar.showError(
                                      rootNav.context,
                                      title: tipFeedbackTitle ?? 'Tip Notice',
                                      message: tipFeedbackMsg,
                                    );
                                  } else {
                                    AppSnackBar.showSuccess(
                                      rootNav.context,
                                      title: tipFeedbackTitle ?? 'Tip Sent! 🎉',
                                      message: tipFeedbackMsg,
                                    );
                                  }
                                }
                              } else {
                                if (!context.mounted) return;
                                setState(() => _isSubmitting = false);
                                AppSnackBar.showError(
                                  context,
                                  title: 'Failed',
                                  message:
                                      response.message ??
                                      'Failed to submit rating.',
                                );
                              }
                            },
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              _selectedTip > 0
                                  ? 'Submit Rating & Pay ₹${_selectedTip.toInt()} Tip'
                                  : 'Submit Rating',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                    ),
                  ),
                  const Gap(8),

                  // View Tax Invoice / Receipt Button
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                    ),
                    icon: const Icon(
                      Icons.receipt_long_outlined,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    label: const Text(
                      'View Trip Tax Receipt',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () {
                      RideInvoiceBottomSheet.show(
                        context,
                        rideId: widget.rideId,
                      );
                    },
                  ),
                  const Gap(4),

                  // Maybe Later Button
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onPressed: _isSubmitting
                          ? null
                          : () {
                              _safePop(false);
                            },
                      child: const Text(
                        'Maybe Later',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
