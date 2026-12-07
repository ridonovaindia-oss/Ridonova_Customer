import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_service.dart';
import '../data/models/ride_models.dart';
import 'report_lost_item_screen.dart';
import 'support/create_ticket_screen.dart';
import 'widgets/ride_invoice_bottom_sheet.dart';

/// Detailed Ride Information Screen (route, fare breakdown, driver info, timestamps,
/// plus quick actions to view receipt, report an issue, or report a lost item).
class RideDetailScreen extends ConsumerStatefulWidget {
  final String rideId;
  final RideHistoryItemModel? initialRide;

  const RideDetailScreen({
    super.key,
    required this.rideId,
    this.initialRide,
  });

  @override
  ConsumerState<RideDetailScreen> createState() => _RideDetailScreenState();
}

class _RideDetailScreenState extends ConsumerState<RideDetailScreen> {
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic> _details = {};

  @override
  void initState() {
    super.initState();
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final apiService = ref.read(apiServiceProvider);
      final resp = await apiService.get<Map<String, dynamic>>(
        ApiEndpoints.riderRideDetails(widget.rideId),
        fromJson: (json) {
          if (json is Map<String, dynamic>) {
            final data = json['data'];
            if (data is Map<String, dynamic>) {
              if (data['ride'] is Map<String, dynamic>) {
                return Map<String, dynamic>.from(data['ride'] as Map);
              }
              return Map<String, dynamic>.from(data);
            }
            if (json['ride'] is Map<String, dynamic>) {
              return Map<String, dynamic>.from(json['ride'] as Map);
            }
            return Map<String, dynamic>.from(json);
          }
          return <String, dynamic>{};
        },
      );

      if (!mounted) return;
      if (resp.isSuccess && resp.data != null && resp.data!.isNotEmpty) {
        setState(() {
          _details = resp.data!;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
          if (widget.initialRide == null) {
            _error = resp.message ?? 'Could not load ride details.';
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (widget.initialRide == null) {
          _error = 'Failed to fetch ride details.';
        }
      });
    }
  }

  double _numVal(dynamic v, [double fallback = 0.0]) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? fallback;
    return fallback;
  }

  String _formatIso(dynamic iso) {
    if (iso == null) return '';
    final raw = iso.toString().trim();
    if (raw.isEmpty) return '';
    try {
      final dt = DateTime.parse(raw).toLocal();
      return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
    } catch (_) {
      return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    final init = widget.initialRide;
    final status = (_details['status'] ?? init?.status ?? 'completed').toString();
    final isCompleted = status.toLowerCase().contains('complete');
    final isCancelled = status.toLowerCase().contains('cancel');
    final statusColor = isCompleted
        ? AppColors.success
        : (isCancelled ? AppColors.error : AppColors.primary);

    final rideNumber = (_details['rideNumber'] ??
            _details['ride_number'] ??
            (init?.tripId.isNotEmpty == true ? init!.tripId : widget.rideId))
        .toString();

    final pickup = (_details['pickupAddress'] ??
            _details['pickup_address'] ??
            (_details['pickup'] is Map ? _details['pickup']['address'] : null) ??
            init?.pickupAddress ??
            'Pickup Location')
        .toString();
    final drop = (_details['dropAddress'] ??
            _details['dropoff_address'] ??
            (_details['drop'] is Map ? _details['drop']['address'] : null) ??
            init?.dropAddress ??
            'Drop Location')
        .toString();

    final vehicleType = (_details['vehicleType'] ??
            _details['vehicle_type'] ??
            init?.vehicleType ??
            'Ride')
        .toString();
    final totalFare = _numVal(
      _details['totalFare'] ?? _details['finalFare'] ?? _details['fare'],
      init?.fare ?? 0.0,
    );
    final baseFare = _numVal(_details['baseFare']);
    final distanceFare = _numVal(_details['distanceFare']);
    final timeFare = _numVal(_details['timeFare']);
    final discountAmt = _numVal(_details['discountAmount']);
    final isAutoRide = vehicleType.toLowerCase().contains('auto') || vehicleType.toLowerCase().contains('rickshaw');
    final gstAmt = isAutoRide ? 0.0 : _numVal(_details['gstAmount']);
    final tipAmt = _numVal(_details['tipAmount'], init?.tipAmount ?? 0.0);
    final surge = _numVal(_details['surgeMultiplier'], 1.0);
    final distanceKm = _numVal(_details['distanceKm'] ?? _details['distance_km'], init?.distance ?? 0.0);
    final durationMins = _numVal(_details['durationMinutes'] ?? _details['duration_minutes']).toInt();
    final paymentMethod = (_details['paymentMethod'] ?? _details['payment_method'] ?? init?.paymentMethod ?? 'CASH').toString().toUpperCase();
    final paymentStatus = (_details['paymentStatus'] ?? (isCompleted ? 'PAID' : status)).toString().toUpperCase();

    final driverMap = _details['driver'] is Map ? Map<String, dynamic>.from(_details['driver'] as Map) : null;
    final driverName = (driverMap?['fullName'] ?? driverMap?['name'] ?? init?.driverName ?? '').toString();
    final vehiclePlate = (driverMap?['vehicleNumber'] ?? init?.vehicleNumber ?? '').toString();
    final vehicleModel = (driverMap?['vehicleModel'] ?? vehicleType).toString();
    final driverRating = _numVal(driverMap?['rating']);

    final createdAt = _formatIso(_details['createdAt'] ?? init?.createdAt);
    final acceptedAt = _formatIso(_details['acceptedAt']);
    final startedAt = _formatIso(_details['startedAt']);
    final completedAt = _formatIso(_details['completedAt']);
    final cancelledAt = _formatIso(_details['cancelledAt']);
    final cancelReason = (_details['cancellationReason'] ?? '').toString();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Ride Details', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: _isLoading && init == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && init == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: AppColors.error),
                        const Gap(12),
                        Text(_error!, textAlign: TextAlign.center),
                        const Gap(12),
                        ElevatedButton(onPressed: _fetchDetails, child: const Text('Retry')),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _fetchDetails,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Header Summary Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '$vehicleType Ride',
                                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                      ),
                                      const Gap(2),
                                      Text(
                                        'Trip #$rideNumber',
                                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    status.toUpperCase(),
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor),
                                  ),
                                ),
                              ],
                            ),
                            if (createdAt.isNotEmpty) ...[
                              const Gap(10),
                              Row(
                                children: [
                                  const Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.textSecondary),
                                  const Gap(6),
                                  Text(createdAt, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                ],
                              ),
                            ],
                            const Divider(height: 22),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _metricTile('Total Fare', '₹${totalFare.toStringAsFixed(2)}'),
                                _metricTile('Distance', distanceKm > 0 ? '${distanceKm.toStringAsFixed(1)} km' : '--'),
                                _metricTile('Duration', durationMins > 0 ? '$durationMins min' : '--'),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Gap(14),

                      // Route Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Route', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                            const Gap(12),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 3),
                                  child: Icon(Icons.circle, size: 11, color: AppColors.success),
                                ),
                                const Gap(10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('PICKUP', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                                      const Gap(2),
                                      Text(pickup, style: const TextStyle(fontSize: 13.5, color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Gap(12),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 3),
                                  child: Icon(Icons.location_on, size: 13, color: AppColors.error),
                                ),
                                const Gap(9),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('DROP-OFF', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                                      const Gap(2),
                                      Text(drop, style: const TextStyle(fontSize: 13.5, color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Gap(14),

                      // Captain & Vehicle Card
                      if (driverName.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                                child: const Icon(Icons.person_rounded, color: AppColors.primary),
                              ),
                              const Gap(12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(driverName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                                    const Gap(2),
                                    Text(
                                      [vehicleModel, if (vehiclePlate.isNotEmpty) vehiclePlate].join(' • '),
                                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                              if (driverRating > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.star_rounded, size: 14, color: Colors.amber),
                                      const Gap(3),
                                      Text(driverRating.toStringAsFixed(1), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const Gap(14),
                      ],

                      // Fare Breakdown Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Fare Breakdown', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                            const Gap(12),
                            if (baseFare > 0) _fareRow('Base Fare', '₹${baseFare.toStringAsFixed(2)}'),
                            if (distanceFare > 0) _fareRow('Distance Charge', '₹${distanceFare.toStringAsFixed(2)}'),
                            if (timeFare > 0) _fareRow('Time & Waiting Charge', '₹${timeFare.toStringAsFixed(2)}'),
                            if (surge > 1.0) _fareRow('Surge Multiplier', '${surge.toStringAsFixed(1)}x'),
                            if (gstAmt > 0) _fareRow('Taxes (GST)', '₹${gstAmt.toStringAsFixed(2)}'),
                            if (discountAmt > 0) _fareRow('Promo Discount', '-₹${discountAmt.toStringAsFixed(2)}', valueColor: AppColors.success),
                            if (tipAmt > 0) _fareRow('Captain Tip', '₹${tipAmt.toStringAsFixed(2)}', valueColor: AppColors.success),
                            const Divider(height: 18),
                            _fareRow('Total Paid', '₹${(totalFare + tipAmt).toStringAsFixed(2)}', isBold: true),
                            const Gap(6),
                            _fareRow('Payment', '$paymentMethod • $paymentStatus'),
                          ],
                        ),
                      ),
                      const Gap(14),

                      // Trip Timeline Card
                      if (createdAt.isNotEmpty || acceptedAt.isNotEmpty || startedAt.isNotEmpty || completedAt.isNotEmpty || cancelledAt.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Trip Timeline', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                              const Gap(10),
                              if (createdAt.isNotEmpty) _fareRow('Booked At', createdAt),
                              if (acceptedAt.isNotEmpty) _fareRow('Captain Assigned', acceptedAt),
                              if (startedAt.isNotEmpty) _fareRow('Trip Started', startedAt),
                              if (completedAt.isNotEmpty) _fareRow('Completed At', completedAt),
                              if (cancelledAt.isNotEmpty) _fareRow('Cancelled At', cancelledAt, valueColor: AppColors.error),
                              if (cancelReason.isNotEmpty) _fareRow('Cancellation Reason', cancelReason, valueColor: AppColors.error),
                            ],
                          ),
                        ),
                        const Gap(16),
                      ],

                      // Action Buttons
                      if (isCompleted)
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.receipt_long_rounded, size: 18),
                            label: const Text('VIEW RECEIPT / DOWNLOAD PDF', style: TextStyle(fontWeight: FontWeight.bold)),
                            onPressed: () {
                              RideInvoiceBottomSheet.show(context, rideId: widget.rideId);
                            },
                          ),
                        ),
                      const Gap(10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                side: const BorderSide(color: AppColors.error),
                                foregroundColor: AppColors.error,
                              ),
                              icon: const Icon(Icons.report_problem_outlined, size: 17),
                              label: const Text('Report Issue', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => CreateTicketScreen(rideId: widget.rideId),
                                  ),
                                );
                              },
                            ),
                          ),
                          if (isCompleted) ...[
                            const Gap(10),
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  side: BorderSide(color: Colors.amber.shade700),
                                  foregroundColor: Colors.amber.shade900,
                                ),
                                icon: const Icon(Icons.luggage_outlined, size: 17),
                                label: const Text('Lost Item', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => ReportLostItemScreen(
                                        rideId: widget.rideId,
                                        pickupAddress: pickup,
                                        dropAddress: drop,
                                        driverName: driverName,
                                        vehiclePlate: vehiclePlate,
                                        createdAt: createdAt,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                      const Gap(24),
                    ],
                  ),
                ),
    );
  }

  Widget _metricTile(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        const Gap(2),
        Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
      ],
    );
  }

  Widget _fareRow(String label, String value, {bool isBold = false, Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isBold ? 14 : 12.5,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              color: isBold ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: isBold ? 15 : 13,
                fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
                color: valueColor ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
