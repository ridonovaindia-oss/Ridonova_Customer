import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../data/models/ride_models.dart';
import '../../providers/ride_provider.dart';
import '../../providers/ride_invoice_provider.dart';
import '../lost_items_screen.dart';
import '../report_lost_item_screen.dart';
import '../ride_detail_screen.dart';
import '../spending_summary_screen.dart';
import '../support/create_ticket_screen.dart';
import '../widgets/ride_invoice_bottom_sheet.dart';
import '../widgets/tip_captain_bottom_sheet.dart';

class MyRidesTab extends ConsumerStatefulWidget {
  const MyRidesTab({super.key});

  @override
  ConsumerState<MyRidesTab> createState() => _MyRidesTabState();
}

class _MyRidesTabState extends ConsumerState<MyRidesTab> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        if (_tabController.index == 0) {
          ref.invalidate(rideHistoryProvider('complete'));
        } else if (_tabController.index == 1) {
          ref.invalidate(rideHistoryProvider('cancel'));
        }
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.invalidate(rideHistoryProvider('complete'));
      ref.invalidate(rideHistoryProvider('cancel'));
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  IconData _getVehicleIcon(String vehicleType) {
    final type = vehicleType.toLowerCase();
    if (type.contains('auto')) return Icons.electric_rickshaw;
    if (type.contains('cab') || type.contains('car') || type.contains('sedan') || type.contains('suv')) return Icons.local_taxi;
    return Icons.two_wheeler;
  }

  @override
  Widget build(BuildContext context) {
    final completedAsync = ref.watch(rideHistoryProvider('complete'));
    final cancelledAsync = ref.watch(rideHistoryProvider('cancel'));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'My Rides',
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.luggage_outlined, color: AppColors.primary),
            tooltip: 'Lost & Found',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LostItemsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.analytics_outlined, color: AppColors.primary),
            tooltip: 'Spending Summary',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SpendingSummaryScreen()),
              );
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(16),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 4, offset: const Offset(0, 2)),
                ],
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              tabs: const [
                Tab(text: 'Completed Rides'),
                Tab(text: 'Cancelled'),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(rideHistoryProvider('complete'));
            },
            child: completedAsync.when(
              data: (res) => _RidesList(rides: res.rides, getIcon: _getVehicleIcon),
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
              error: (err, _) => Center(child: Text('Error: $err', style: const TextStyle(color: AppColors.error))),
            ),
          ),
          RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(rideHistoryProvider('cancel'));
            },
            child: cancelledAsync.when(
              data: (res) => _RidesList(rides: res.rides, getIcon: _getVehicleIcon),
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
              error: (err, _) => Center(child: Text('Error: $err', style: const TextStyle(color: AppColors.error))),
            ),
          ),
        ],
      ),
    );
  }
}

class _RidesList extends StatelessWidget {
  final List<RideHistoryItemModel> rides;
  final IconData Function(String) getIcon;

  const _RidesList({required this.rides, required this.getIcon});

  String _formatDate(String isoString) {
    if (isoString.isEmpty) return '';
    try {
      final dateTime = DateTime.parse(isoString).toLocal();
      return DateFormat('dd MMM yyyy, hh:mm a').format(dateTime);
    } catch (_) {
      return isoString;
    }
  }

  void _showInvoiceOptions(BuildContext context, String rideId) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Text(
                'Trip Invoice & Receipt',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Choose how you would like to view or download your invoice:',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.receipt_long, color: AppColors.primary),
                ),
                title: const Text('View Breakdown', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('View itemized fare, taxes, and payment details'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(ctx);
                  RideInvoiceBottomSheet.show(context, rideId: rideId);
                },
              ),
              const Divider(),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.teal.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.picture_as_pdf_outlined, color: Colors.teal),
                ),
                title: const Text('Download / Print PDF', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Open printable digital tax invoice in browser'),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () {
                  Navigator.pop(ctx);
                  RideInvoiceLauncher.launchPrintableInvoice(context, rideId);
                },
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (rides.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 150),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey.shade400),
                const Gap(16),
                const Text(
                  'No rides found',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: rides.length,
      itemBuilder: (context, index) {
        final ride = rides[index];
        final canonicalRideId = ride.id.isNotEmpty ? ride.id : ride.tripId;
        final isCompleted = ride.status.toLowerCase().contains('complete');
        final statusColor = isCompleted ? AppColors.success : AppColors.error;

        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => RideDetailScreen(
                  rideId: canonicalRideId,
                  initialRide: ride,
                ),
              ),
            );
          },
          child: Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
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
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(getIcon(ride.vehicleType), color: AppColors.primary, size: 22),
                        ),
                        const Gap(12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ride.vehicleType.isNotEmpty ? '${ride.vehicleType} Ride' : 'Ride',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                _formatDate(ride.createdAt),
                                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Gap(8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      ride.status.toUpperCase(),
                      style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1),
              ),
              Row(
                children: [
                  Column(
                    children: [
                      const Icon(Icons.circle, size: 10, color: Colors.green),
                      Container(width: 2, height: 24, color: Colors.grey.shade300),
                      const Icon(Icons.location_on, size: 14, color: AppColors.error),
                    ],
                  ),
                  const Gap(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ride.pickupAddress,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const Gap(16),
                        Text(
                          ride.dropAddress,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '₹${ride.fare.toInt()}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  Flexible(
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (isCompleted) ...[
                          if (ride.tipAmount > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.green.shade300),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.volunteer_activism, size: 12, color: Colors.green),
                                  const Gap(4),
                                  Text(
                                    'Tipped ₹${ride.tipAmount % 1 == 0 ? ride.tipAmount.toInt() : ride.tipAmount.toStringAsFixed(0)} ✓',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: Colors.green.shade800,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: Size.zero,
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                side: const BorderSide(color: Colors.pinkAccent),
                              ),
                              icon: const Icon(Icons.volunteer_activism_outlined, size: 13, color: Colors.pinkAccent),
                              label: const Text(
                                'Tip Captain',
                                style: TextStyle(fontSize: 11, color: Colors.pinkAccent, fontWeight: FontWeight.bold),
                              ),
                              onPressed: () {
                                TipCaptainBottomSheet.show(
                                  context,
                                  rideId: canonicalRideId,
                                  driverName: ride.driverName.isNotEmpty ? ride.driverName : 'Captain',
                                );
                              },
                            ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: Size.zero,
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              side: const BorderSide(color: AppColors.primary),
                            ),
                            icon: const Icon(Icons.receipt_outlined, size: 14, color: AppColors.primary),
                            label: const Text('Receipt', style: TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.bold)),
                            onPressed: () {
                              _showInvoiceOptions(context, canonicalRideId);
                            },
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: Size.zero,
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              side: BorderSide(color: Colors.amber.shade700),
                            ),
                            icon: Icon(Icons.luggage_outlined, size: 14, color: Colors.amber.shade800),
                            label: Text('Lost Item', style: TextStyle(fontSize: 11, color: Colors.amber.shade900, fontWeight: FontWeight.bold)),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ReportLostItemScreen(
                                    rideId: canonicalRideId,
                                    pickupAddress: ride.pickupAddress,
                                    dropAddress: ride.dropAddress,
                                    driverName: ride.driverName,
                                    vehiclePlate: ride.vehicleNumber,
                                    createdAt: ride.createdAt,
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: Size.zero,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            side: BorderSide(color: Colors.grey.shade300),
                          ),
                          icon: const Icon(Icons.report_problem_outlined, size: 14, color: AppColors.textSecondary),
                          label: const Text('Report', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => CreateTicketScreen(
                                  rideId: canonicalRideId,
                                ),
                              ),
                            );
                          },
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: Size.zero,
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => RideDetailScreen(
                                  rideId: canonicalRideId,
                                  initialRide: ride,
                                ),
                              ),
                            );
                          },
                          child: const Text('Details >', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 11)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        );
      },
    );
  }
}
