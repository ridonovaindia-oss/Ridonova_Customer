import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/app_snackbar.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../providers/tip_provider.dart';
import '../../providers/wallet_provider.dart';

class TipCaptainBottomSheet extends ConsumerStatefulWidget {
  final String rideId;
  final String driverName;
  final double initialTip;

  const TipCaptainBottomSheet({
    super.key,
    required this.rideId,
    this.driverName = 'Captain',
    this.initialTip = 20.0,
  });

  static Future<bool?> show(
    BuildContext context, {
    required String rideId,
    String driverName = 'Captain',
    double initialTip = 20.0,
  }) async {
    return await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => TipCaptainBottomSheet(
        rideId: rideId,
        driverName: driverName,
        initialTip: initialTip,
      ),
    );
  }

  @override
  ConsumerState<TipCaptainBottomSheet> createState() => _TipCaptainBottomSheetState();
}

class _TipCaptainBottomSheetState extends ConsumerState<TipCaptainBottomSheet> {
  late double _selectedAmount;
  bool _isCustom = false;
  final _customAmountController = TextEditingController();
  String _selectedMethod = 'wallet'; // 'wallet' or 'online'
  final _formKey = GlobalKey<FormState>();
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
    _selectedAmount = widget.initialTip;
    if (![10.0, 20.0, 50.0, 100.0].contains(widget.initialTip) && widget.initialTip > 0) {
      _isCustom = true;
      _customAmountController.text = widget.initialTip.toInt().toString();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(walletProvider.notifier).loadWallet(showLoader: false);
      ref.read(tipProvider.notifier).resetState();
    });
  }

  @override
  void dispose() {
    _customAmountController.dispose();
    super.dispose();
  }

  double get _effectiveAmount {
    if (_isCustom) {
      final parsed = double.tryParse(_customAmountController.text.trim()) ?? 0.0;
      return parsed;
    }
    return _selectedAmount;
  }

  @override
  Widget build(BuildContext context) {
    final walletState = ref.watch(walletProvider);
    final tipState = ref.watch(tipProvider);
    final user = ref.watch(authProvider).user;

    final effectiveAmt = _effectiveAmount;
    final hasEnoughWallet = walletState.balance >= effectiveAmt;
    final deficit = (effectiveAmt - walletState.balance).clamp(0.0, 500.0);
    final isProcessing = tipState.isProcessing;

    // Listen for tip status outcomes
    ref.listen<TipState>(tipProvider, (previous, next) {
      if (next.isSuccess && previous?.isSuccess != true) {
        if (!_hasPopped && mounted) {
          _hasPopped = true;
          final rootNav = Navigator.maybeOf(context, rootNavigator: true);
          final msg = next.successMessage ?? '₹${effectiveAmt.toInt()} tip sent to ${widget.driverName}!';
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && Navigator.of(context).canPop()) {
              Navigator.of(context).pop(true);
            }
            if (rootNav != null && rootNav.mounted) {
              AppSnackBar.showSuccess(
                rootNav.context,
                title: 'Tip Sent! 🎉',
                message: msg,
              );
            }
          });
        }
      } else if (next.errorMessage != null && previous?.errorMessage != next.errorMessage) {
        AppSnackBar.showError(
          context,
          title: 'Tip Notice',
          message: next.errorMessage!,
        );
      }
    });

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top drag handle
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const Gap(14),

                // Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.pink.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.volunteer_activism, color: Colors.pinkAccent, size: 24),
                    ),
                    const Gap(12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tip ${widget.driverName}',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                          ),
                          const Text(
                            '100% of your tip goes directly to the captain.',
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppColors.textSecondary),
                      onPressed: isProcessing ? null : () => _safePop(false),
                    ),
                  ],
                ),
                const Gap(16),

                // Quick Tip Preset Chips
                const Text(
                  'Select Tip Amount (Optional):',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                const Gap(10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final amt in [10.0, 20.0, 50.0, 100.0])
                      ChoiceChip(
                        label: Text('₹${amt.toInt()}'),
                        selected: !_isCustom && _selectedAmount == amt,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: (!_isCustom && _selectedAmount == amt) ? Colors.white : AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        onSelected: isProcessing
                            ? null
                            : (selected) {
                                if (selected) {
                                  setState(() {
                                    _isCustom = false;
                                    _selectedAmount = amt;
                                    _customAmountController.clear();
                                  });
                                }
                              },
                      ),
                    ChoiceChip(
                      label: const Text('Custom'),
                      selected: _isCustom,
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: _isCustom ? Colors.white : AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      onSelected: isProcessing
                          ? null
                          : (selected) {
                              setState(() {
                                _isCustom = true;
                                if (_customAmountController.text.isEmpty) {
                                  _customAmountController.text = '150';
                                }
                              });
                            },
                    ),
                  ],
                ),

                // Custom Amount Input
                if (_isCustom) ...[
                  const Gap(12),
                  TextFormField(
                    controller: _customAmountController,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.currency_rupee, color: AppColors.primary, size: 20),
                      hintText: 'Enter amount (₹10 - ₹500)',
                      hintStyle: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    validator: (val) {
                      final n = double.tryParse(val?.trim() ?? '');
                      if (n == null) return 'Please enter a valid amount';
                      if (n < 10) return 'Minimum tip is ₹10';
                      if (n > 500) return 'Maximum tip is ₹500';
                      return null;
                    },
                    onChanged: (_) => setState(() {}),
                  ),
                ],

                const Gap(18),
                const Text(
                  'Choose Payment Method:',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                const Gap(10),

                // Option 1: Ridonova Wallet
                GestureDetector(
                  onTap: isProcessing
                      ? null
                      : () {
                          setState(() {
                            _selectedMethod = 'wallet';
                          });
                        },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _selectedMethod == 'wallet' ? AppColors.primary : Colors.grey.shade300,
                        width: _selectedMethod == 'wallet' ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _selectedMethod == 'wallet'
                                ? AppColors.primary.withValues(alpha: 0.12)
                                : Colors.grey.shade100,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.account_balance_wallet,
                            color: _selectedMethod == 'wallet' ? AppColors.primary : AppColors.textSecondary,
                            size: 20,
                          ),
                        ),
                        const Gap(12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Text('Ridonova Wallet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                                  const Gap(6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: hasEnoughWallet ? Colors.green.shade50 : Colors.amber.shade50,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: hasEnoughWallet ? Colors.green.shade300 : Colors.amber.shade300,
                                        width: 0.6,
                                      ),
                                    ),
                                    child: Text(
                                      hasEnoughWallet ? 'Sufficient' : 'Low Balance',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.bold,
                                        color: hasEnoughWallet ? Colors.green.shade800 : Colors.amber.shade900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const Gap(2),
                              Text(
                                'Balance: ₹${walletState.balance.toStringAsFixed(2)}${!hasEnoughWallet ? " (Deficit: ₹${deficit.toStringAsFixed(0)})" : " • 1-tap instant"}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: hasEnoughWallet ? AppColors.textSecondary : Colors.amber.shade900,
                                  fontWeight: hasEnoughWallet ? FontWeight.normal : FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          _selectedMethod == 'wallet' ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                          color: _selectedMethod == 'wallet' ? AppColors.primary : Colors.grey,
                        ),
                      ],
                    ),
                  ),
                ),
                const Gap(8),

                // Option 2: UPI / Online Payment (Razorpay)
                GestureDetector(
                  onTap: isProcessing
                      ? null
                      : () {
                          setState(() {
                            _selectedMethod = 'online';
                          });
                        },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _selectedMethod == 'online' ? AppColors.primary : Colors.grey.shade300,
                        width: _selectedMethod == 'online' ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _selectedMethod == 'online'
                                ? AppColors.primary.withValues(alpha: 0.12)
                                : Colors.grey.shade100,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.qr_code_2_outlined,
                            color: _selectedMethod == 'online' ? AppColors.primary : AppColors.textSecondary,
                            size: 20,
                          ),
                        ),
                        const Gap(12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('UPI / Online Payment', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                              Text('Google Pay, PhonePe, Paytm, UPI, Cards', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                        Icon(
                          _selectedMethod == 'online' ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                          color: _selectedMethod == 'online' ? AppColors.primary : Colors.grey,
                        ),
                      ],
                    ),
                  ),
                ),
                const Gap(20),

                // Primary Action Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: Size.zero,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: isProcessing
                        ? null
                        : () async {
                            if (_isCustom && !_formKey.currentState!.validate()) {
                              return;
                            }

                            final amt = _effectiveAmount;
                            if (amt < 10 || amt > 500) {
                              AppSnackBar.showError(context, title: 'Invalid Amount', message: 'Tip amount must be between ₹10 and ₹500.');
                              return;
                            }

                            if (_selectedMethod == 'wallet') {
                              if (!hasEnoughWallet) {
                                // Insufficient wallet balance notice
                                AppSnackBar.showError(
                                  context,
                                  title: 'Low Wallet Balance',
                                  message: 'Your wallet has ₹${walletState.balance.toStringAsFixed(0)}. Please select UPI / Online to pay directly.',
                                );
                                setState(() {
                                  _selectedMethod = 'online';
                                });
                                return;
                              }

                              await ref.read(tipProvider.notifier).payTipWithWallet(
                                    rideId: widget.rideId,
                                    amount: amt,
                                  );
                            } else {
                              // Online Razorpay Tip
                              await ref.read(tipProvider.notifier).payTipWithOnline(
                                    rideId: widget.rideId,
                                    amount: amt,
                                    userName: user?.fullName ?? '',
                                    userPhone: user?.phone ?? '',
                                    userEmail: user?.email ?? '',
                                  );
                            }
                          },
                    child: isProcessing
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : Text(
                            'Pay ₹${effectiveAmt > 0 ? (effectiveAmt % 1 == 0 ? effectiveAmt.toInt() : effectiveAmt.toStringAsFixed(0)) : "0"} Tip to Captain',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
                const Gap(8),

                // Optional "Skip / Maybe Later" Button
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                    onPressed: isProcessing ? null : () => Navigator.of(context).pop(false),
                    child: const Text(
                      'No Tip / Maybe Later',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

