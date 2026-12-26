import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/models/pending_ride_payment_model.dart';
import '../providers/pending_ride_payment_provider.dart';
import '../providers/ride_provider.dart';
import 'tabs/all_services_tab.dart';
import 'tabs/my_rides_tab.dart';
import 'tabs/profile_tab.dart';
import 'tabs/ride_tab.dart';
import 'widgets/pending_ride_payment.dart';

class MainDashboardScreen extends ConsumerStatefulWidget {
  const MainDashboardScreen({super.key});

  @override
  ConsumerState<MainDashboardScreen> createState() => _MainDashboardScreenState();
}

class _MainDashboardScreenState extends ConsumerState<MainDashboardScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;

  final List<Widget> _tabs = const [RideTab(), AllServicesTab(), MyRidesTab(), ProfileTab()];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(pendingRidePaymentProvider.notifier).refresh(reset: true);
      // Fetch user profile from GET /api/users/me in the background when arriving on HomeScreen
      ref.read(authProvider.notifier).fetchUserProfile();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) ref.read(pendingRidePaymentProvider.notifier).refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasActiveRide = ref.watch(rideProvider.select((s) => s.currentRide != null));

    ref.listen<PendingRidePaymentModel?>(pendingRidePaymentProvider, (previous, next) {
      if (next == null || next.rideId == previous?.rideId) return;
      if (ref.read(rideProvider).currentRide != null) return; // never cover a live trip; the banner stays
      showPendingRidePayment(context, ref, next);
    });

    return PopScope(
      canPop: !hasActiveRide && _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_currentIndex != 0) {
          setState(() => _currentIndex = 0);
          return;
        }
        if (hasActiveRide) {
          // Keep live trip view intact on back press; re-sync active ride & route safely
          ref.read(rideProvider.notifier).checkActiveRideOnStartup();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Your ride is in progress. Live tracking remains active.'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      },
      child: Scaffold(
      body: IndexedStack(index: _currentIndex, children: _tabs),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: BottomNavigationBar(
              currentIndex: _currentIndex,
              elevation: 0,
              onTap: (index) {
                if (index == 2) {
                  ref.invalidate(rideHistoryProvider('complete'));
                  ref.invalidate(rideHistoryProvider('cancel'));
                  ref.invalidate(rideHistoryProvider('all'));
                }
                setState(() {
                  _currentIndex = index;
                });
              },
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.transparent,
              selectedItemColor: AppColors.primary,
              unselectedItemColor: const Color(0xFF94A3B8),
              selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 11),
              items: const [
                BottomNavigationBarItem(
                  icon: Padding(padding: EdgeInsets.only(bottom: 2), child: Icon(Icons.home_outlined)),
                  activeIcon: Padding(padding: EdgeInsets.only(bottom: 2), child: Icon(Icons.home_rounded)),
                  label: 'Ride',
                ),
                BottomNavigationBarItem(
                  icon: Padding(padding: EdgeInsets.only(bottom: 2), child: Icon(Icons.grid_view_outlined)),
                  activeIcon: Padding(padding: EdgeInsets.only(bottom: 2), child: Icon(Icons.grid_view_rounded)),
                  label: 'All Services',
                ),
                BottomNavigationBarItem(
                  icon: Padding(padding: EdgeInsets.only(bottom: 2), child: Icon(Icons.receipt_long_outlined)),
                  activeIcon: Padding(padding: EdgeInsets.only(bottom: 2), child: Icon(Icons.receipt_long_rounded)),
                  label: 'My Rides',
                ),
                BottomNavigationBarItem(
                  icon: Padding(padding: EdgeInsets.only(bottom: 2), child: Icon(Icons.person_outline_rounded)),
                  activeIcon: Padding(padding: EdgeInsets.only(bottom: 2), child: Icon(Icons.person_rounded)),
                  label: 'Profile',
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
