import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../data/repositories/ride_repository.dart';

/// Live waiting countdown & waiting charge alert shown to the Customer once
/// the Captain arrives at the pickup location (Section 5.24).
class RiderWaitingBanner extends ConsumerStatefulWidget {
  final String rideId;

  const RiderWaitingBanner({super.key, required this.rideId});

  @override
  ConsumerState<RiderWaitingBanner> createState() => _RiderWaitingBannerState();
}

class _RiderWaitingBannerState extends ConsumerState<RiderWaitingBanner> {
  Timer? _tickTimer;
  Timer? _syncTimer;

  int _waitingSeconds = 0;
  int _freeWindowSeconds = 180;
  int _driverCancelThresholdSeconds = 300;
  double _ratePerMin = 2.0;

  @override
  void initState() {
    super.initState();
    _syncFromServer();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _waitingSeconds += 1;
      });
    });
    _syncTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      _syncFromServer();
    });
  }

  @override
  void didUpdateWidget(covariant RiderWaitingBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rideId != widget.rideId) {
      _waitingSeconds = 0;
      _syncFromServer();
    }
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _syncTimer?.cancel();
    super.dispose();
  }

  Future<void> _syncFromServer() async {
    if (widget.rideId.trim().isEmpty) return;
    try {
      final res = await ref.read(rideRepositoryProvider).getWaitingDetails(widget.rideId);
      if (!mounted) return;
      if (res.isSuccess && res.data != null) {
        final d = res.data!;
        setState(() {
          if (d.waitingSeconds >= _waitingSeconds || _waitingSeconds == 0) {
            _waitingSeconds = d.waitingSeconds;
          }
          _freeWindowSeconds = d.freeWaitingWindowSeconds;
          _driverCancelThresholdSeconds = d.driverCancelThresholdSeconds;
          _ratePerMin = d.waitingChargePerMinute;
        });
      }
    } catch (_) {}
  }

  String _formatMmSs(int totalSeconds) {
    final s = totalSeconds < 0 ? 0 : totalSeconds;
    final mins = s ~/ 60;
    final secs = s % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final freeRemaining = (_freeWindowSeconds - _waitingSeconds).clamp(0, _freeWindowSeconds);
    final cancelUnlockIn =
        (_driverCancelThresholdSeconds - _waitingSeconds).clamp(0, _driverCancelThresholdSeconds);
    final isCharging = _waitingSeconds > _freeWindowSeconds;
    final isCancelEligible = _waitingSeconds >= _driverCancelThresholdSeconds;
    final billableMins =
        isCharging ? ((_waitingSeconds - _freeWindowSeconds) / 60).ceil() : 0;
    final waitingCharge = billableMins * _ratePerMin;

    final Color bgColor = isCancelEligible
        ? const Color(0xFFFEF2F2)
        : (isCharging ? const Color(0xFFFFFBEB) : const Color(0xFFECFDF5));
    final Color borderColor = isCancelEligible
        ? const Color(0xFFFECACA)
        : (isCharging ? const Color(0xFFFDE68A) : const Color(0xFFA7F3D0));
    final Color accentColor = isCancelEligible
        ? const Color(0xFFB91C1C)
        : (isCharging ? const Color(0xFFB45309) : const Color(0xFF047857));

    final String title = isCancelEligible
        ? 'Waiting Fee Active: ₹${waitingCharge.toStringAsFixed(0)} (₹${_ratePerMin.toStringAsFixed(0)}/min)'
        : (isCharging
            ? 'Waiting Charges Active: ₹${waitingCharge.toStringAsFixed(0)} (₹${_ratePerMin.toStringAsFixed(0)}/min)'
            : 'Free Waiting: ${_formatMmSs(freeRemaining)} remaining');

    final String subtitle = isCancelEligible
        ? '5+ min passed • Captain can cancel now & keep waiting charges'
        : (isCharging
            ? 'Please board soon • Captain may cancel in ${_formatMmSs(cancelUnlockIn)}'
            : 'Please meet your captain • ₹${_ratePerMin.toStringAsFixed(0)}/min applies after 3 mins');

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(
            isCancelEligible
                ? Icons.warning_amber_rounded
                : (isCharging ? Icons.timer_rounded : Icons.hourglass_bottom_rounded),
            color: accentColor,
            size: 18,
          ),
          const Gap(8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: accentColor,
                  ),
                ),
                const Gap(2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: accentColor.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          const Gap(6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor),
            ),
            child: Text(
              _formatMmSs(_waitingSeconds),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: accentColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
