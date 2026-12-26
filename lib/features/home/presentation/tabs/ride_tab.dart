import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/services/permission_service.dart';
import '../../../../core/utils/app_snackbar.dart';
import '../../../map/presentation/map_view.dart';
import '../../data/models/ride_models.dart';
import '../../data/models/emergency_contact_model.dart';
import '../../data/repositories/ride_repository.dart';
import '../../providers/emergency_provider.dart';
import '../../providers/favorite_drivers_provider.dart';
import '../../providers/pending_ride_payment_provider.dart';
import '../../providers/ride_provider.dart';
import '../../../../core/widgets/shimmer_widget.dart';
import '../location_search_screen.dart';
import '../notifications_screen.dart';
import '../promo_offers_screen.dart';
import '../ride_chat_screen.dart';
import '../safety_toolkit_screen.dart';
import '../wallet_screen.dart';
import '../../providers/ride_chat_provider.dart';
import '../widgets/cancel_ride_bottom_sheet.dart';
import '../widgets/home_shimmer_loading.dart';
import '../widgets/pending_ride_payment.dart';
import '../widgets/rate_captain_dialog.dart';
import '../widgets/rider_waiting_banner.dart';
import '../widgets/trip_completion_payment_dialog.dart';

class RideTab extends ConsumerStatefulWidget {
  const RideTab({super.key});

  @override
  ConsumerState<RideTab> createState() => _RideTabState();
}

class _RideTabState extends ConsumerState<RideTab> {
  bool _isCancelling = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _requestPermissionAndGetLocation();
    });
  }

  Future<void> _requestPermissionAndGetLocation() async {
    final permissionService = ref.read(permissionServiceProvider);
    final hasPermission = await permissionService
        .ensureLocationServiceAndPermission(context);
    if (hasPermission) {
      _getCurrentUserLocation();
    } else {
      // If permission is not granted or GPS is unavailable, fall back to default location
      await ref
          .read(rideProvider.notifier)
          .updatePickupFromCoordinates(const LatLng(28.6139, 77.2090));
    }
  }

  Future<void> _getCurrentUserLocation() async {
    ref.read(rideProvider.notifier).setFetchingLocation(true);
    final locationService = ref.read(locationServiceProvider);
    final position = await locationService.getCurrentLocation();
    if (position != null) {
      final userLatLng = LatLng(position.latitude, position.longitude);
      await ref
          .read(rideProvider.notifier)
          .updatePickupFromCoordinates(userLatLng);
    } else {
      if (mounted) {
        AppSnackBar.showError(
          context,
          title: 'Location Notice',
          message:
              'Could not fetch current GPS location. Please ensure GPS is enabled.',
        );
      }
      await ref
          .read(rideProvider.notifier)
          .updatePickupFromCoordinates(const LatLng(28.6139, 77.2090));
    }
  }

  double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadiusKm = 6371.0;
    final double dLat = (lat2 - lat1) * math.pi / 180.0;
    final double dLon = (lon2 - lon1) * math.pi / 180.0;
    final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  String _getVehicleImageAsset(String vehicleTypeName) {
    final name = vehicleTypeName.toLowerCase();
    if (name.contains('bike')) return 'assets/vehicle/bike.png';
    if (name.contains('auto')) return 'assets/vehicle/auto.png';
    if (name.contains('suv')) return 'assets/vehicle/suv.png';
    if (name.contains('mini')) return 'assets/vehicle/mini.png';
    return 'assets/vehicle/car.png';
  }

  Future<void> _makeEmergencyCall(String number) async {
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
          message: 'Unable to open phone dialer for $number.',
        );
      }
    }
  }

  void _handleTriggerSos(BuildContext context, String rideId) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: const [
              Icon(Icons.warning_amber_rounded, color: Colors.red, size: 28),
              Gap(10),
              Flexible(
                child: Text(
                  'Trigger Emergency SOS?',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          content: const Text(
            'Are you sure you want to trigger SOS? This will alert our 24x7 Emergency Control Room and send your live location to your emergency contacts.',
            style: TextStyle(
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
                backgroundColor: Colors.red.shade600,
                foregroundColor: Colors.white,
                minimumSize: Size.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
              ),
              onPressed: () async {
                Navigator.pop(dialogCtx);
                await _executeTriggerSos(context, rideId);
              },
              child: const Text(
                'TRIGGER SOS',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _executeTriggerSos(BuildContext context, String rideId) async {
    AppSnackBar.showAlert(
      context,
      title: 'Triggering SOS',
      message: 'Fetching GPS location and contacting Control Room...',
    );

    double? lat = ref.read(rideProvider).pickupLocation?.latitude;
    double? lng = ref.read(rideProvider).pickupLocation?.longitude;

    try {
      final pos = await ref.read(locationServiceProvider).getCurrentLocation();
      if (pos != null) {
        lat = pos.latitude;
        lng = pos.longitude;
      }
    } catch (_) {}

    final alert = await ref
        .read(emergencyProvider.notifier)
        .triggerSos(rideId: rideId, lat: lat, lng: lng);

    if (!context.mounted) return;

    if (alert != null) {
      _showSosActiveDialog(context, alert);
    } else {
      final err =
          ref.read(emergencyProvider).errorMessage ??
          'Could not trigger SOS. Dial 112 immediately.';
      AppSnackBar.showError(
        context,
        title: '🚨 Emergency Notice',
        message: err,
      );
    }
  }

  void _showSosActiveDialog(BuildContext context, SosAlertResponseModel alert) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.all(22.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.emergency_rounded,
                    size: 48,
                    color: Colors.red.shade600,
                  ),
                ),
                const Gap(16),
                const Text(
                  '🚨 SOS Alert Active',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFDC2626),
                    letterSpacing: -0.5,
                  ),
                ),
                const Gap(6),
                Text(
                  'Alert ID: #${alert.alertId}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Gap(6),
                Text(
                  alert.contactsNotified > 0
                      ? '${alert.contactsNotified} emergency contact(s) notified with your live tracking location via SMS.'
                      : 'Alert sent to Control Room. Tip: Add emergency contacts in Safety Toolkit so your family is notified too.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: alert.contactsNotified > 0
                        ? const Color(0xFF16A34A)
                        : Colors.orange.shade800,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Gap(22),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade600,
                      foregroundColor: Colors.white,
                      elevation: 2,
                      minimumSize: Size.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.local_police, size: 20),
                    label: const Text(
                      'Call Police (112)',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                    onPressed: () => _makeEmergencyCall('112'),
                  ),
                ),
                const Gap(12),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1E40AF),
                      minimumSize: Size.zero,
                      side: const BorderSide(
                        color: Color(0xFF1E40AF),
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.support_agent, size: 20),
                    label: const Text(
                      'Call Ridonova Safety Helpline',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    onPressed: () => _makeEmergencyCall('1800123456'),
                  ),
                ),
                const Gap(14),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                    'Dismiss Alert Banner',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  bool _isShowingCompletionFlow = false;

  Future<void> _showTripCompletedDialog(
    BuildContext context,
    RideModel ride,
  ) async {
    if (_isShowingCompletionFlow) return;
    _isShowingCompletionFlow = true;
    try {
      final paid = await TripCompletionPaymentDialog.show(context, ride);
      if (paid == true && context.mounted) {
        // Yield a short beat so the payment sheet's pop finishes unlocking Navigator
        await Future<void>.delayed(const Duration(milliseconds: 60));
        if (!context.mounted) return;
        await RateCaptainDialog.show(
          context,
          rideId: ride.rideId,
          captainName: ride.captain?.name ?? 'Captain',
        );
        if (context.mounted) {
          AppSnackBar.showSuccess(
            context,
            title: 'Ride Completed 🎉',
            message:
                'Payment received and ride completed. Thank you for riding with Ridonova!',
          );
        }
      }
    } finally {
      _isShowingCompletionFlow = false;
      if (mounted) ref.read(pendingRidePaymentProvider.notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final rideState = ref.watch(rideProvider);

    ref.listen(rideProvider, (previous, next) {
      if (next.completedRide != null &&
          previous?.completedRide != next.completedRide) {
        final completedRide = next.completedRide!;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref.read(rideProvider.notifier).clearCompletedRide();
          _showTripCompletedDialog(context, completedRide);
        });
      } else if (previous?.currentRide != null &&
          next.currentRide == null &&
          next.completedRide == null) {
        final prevStatus = previous?.currentRide?.status;
        if (prevStatus == RideStatus.cancelled) {
          AppSnackBar.showError(
            context,
            title: 'Ride Cancelled',
            message: 'The ride was cancelled.',
          );
        }
      }
    });

    final isLocationFetched =
        rideState.pickupLocation != null &&
        !rideState.isFetchingLocation &&
        rideState.pickupAddress != null &&
        rideState.pickupAddress!.trim().isNotEmpty &&
        rideState.pickupAddress != 'Fetching location...' &&
        rideState.pickupAddress != 'Fetching current location...' &&
        rideState.pickupAddress != 'Locating...';

    return Scaffold(
      body: Stack(
        children: [
          // 1. Map View with markers and polyline route
          const MapViewWidget(),

          // Rapido-style Fixed Center Pin (Only shown on RideTab when selecting pickup / before drop is chosen)
          if (rideState.currentRide == null && rideState.dropLocation == null)
            Align(
              alignment: const Alignment(0.0, -0.25),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  !isLocationFetched
                      ? const ShimmerPickupBadge()
                      : Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF14934c), // Solid green
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.25),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Text(
                            'Pickup Point',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: Colors.white,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                  const Gap(4),
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: const Color(0xFF14934c),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 3,
                    height: 24,
                    color: const Color(0xFF14934c),
                  ),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFF14934c),
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ),

          // 3. Top Action Buttons (Back / GPS Re-center & Notifications / SOS — never overlapping status bar or each other)
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Only show Back button when selecting drop BEFORE booking — NEVER during an active ride!
                    if (rideState.dropLocation != null && rideState.currentRide == null) ...[
                      CircleAvatar(
                        backgroundColor: Colors.white,
                        child: IconButton(
                          icon: const Icon(
                            Icons.arrow_back,
                            color: AppColors.textPrimary,
                          ),
                          onPressed: () {
                            ref.read(rideProvider.notifier).clearDropLocation();
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const LocationSearchScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                      const Gap(10),
                    ],
                    // Re-center GPS Location Button
                    CircleAvatar(
                      backgroundColor: Colors.white,
                      child: IconButton(
                        icon: const Icon(
                          Icons.my_location,
                          color: AppColors.primary,
                        ),
                        onPressed: () {
                          _getCurrentUserLocation();
                        },
                      ),
                    ),
                  ],
                ),

                // Notifications & Active Ride SOS Button
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (rideState.currentRide != null) ...[
                      GestureDetector(
                        onTap: () => _handleTriggerSos(
                          context,
                          rideState.currentRide!.rideId,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDC2626),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.red.withValues(alpha: 0.35),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.emergency,
                                size: 16,
                                color: Colors.white,
                              ),
                              Gap(5),
                              Text(
                                'SOS',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12.5,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Gap(10),
                    ],
                    CircleAvatar(
                      backgroundColor: Colors.white,
                      child: IconButton(
                        icon: const Icon(
                          Icons.notifications_outlined,
                          color: AppColors.textPrimary,
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const NotificationsScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 4. Draggable Scrollable Bottom Sheet (Switches between Initial Search, Vehicle Selection & Active Ride Tracking)
          DraggableScrollableSheet(
            initialChildSize: rideState.currentRide != null
                ? 0.56
                : (rideState.dropLocation == null ? 0.38 : 0.48),
            minChildSize: 0.22,
            maxChildSize: 0.78,
            snap: true,
            snapSizes: const [0.22, 0.38, 0.48, 0.56, 0.78],
            builder: (context, scrollController) {
              return Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 15,
                      spreadRadius: 3,
                    ),
                  ],
                ),
                child: !isLocationFetched
                    ? HomeScreenShimmerLoading(
                        scrollController: scrollController,
                      )
                    : (rideState.currentRide != null
                          ? _buildActiveRideContent(
                              context,
                              rideState,
                              scrollController,
                            )
                          : (rideState.dropLocation == null
                                ? _buildLocationSelectionContent(
                                    context,
                                    rideState,
                                    scrollController,
                                  )
                                : _buildVehicleSelectionContent(
                                    context,
                                    rideState,
                                    scrollController,
                                  ))),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Active Ride & Driver En-Route Tracking Bottom Sheet (Premium Uber/Rapido Style)
  Widget _buildActiveRideContent(
    BuildContext context,
    RideState rideState,
    ScrollController scrollController,
  ) {
    final ride = rideState.currentRide!;
    final captain = ride.captain;
    final displayName =
        (captain != null &&
            captain.name.isNotEmpty &&
            captain.name.toLowerCase() != 'user' &&
            captain.name.toLowerCase() != 'driver')
        ? captain.name
        : 'Captain';
    final displayPlate =
        (captain != null &&
            captain.vehicleNumber.isNotEmpty &&
            captain.vehicleNumber.toUpperCase() != 'UNKNOWN')
        ? captain.vehicleNumber
        : 'Plate pending';
    final liveUpdate = rideState.liveDriverLocation;
    final isSearching = ride.status == RideStatus.searching;
    final isArrived = ride.status == RideStatus.arrived;
    final isInProgress = ride.status == RideStatus.inProgress;

    String headerTitle = 'Finding your driver...';
    String headerSubtitle = 'Please wait while nearby captains are notified';
    if (ride.status == RideStatus.accepted) {
      headerTitle = 'Driver is on the way';
      headerSubtitle = 'Meet captain at the pickup spot';
    } else if (ride.status == RideStatus.arrived) {
      headerTitle = 'Driver has arrived 📍';
      headerSubtitle = 'Captain is waiting at your pickup point';
    } else if (ride.status == RideStatus.inProgress) {
      headerTitle = 'Heading to destination';
      headerSubtitle = 'Trip is active • Sit back and relax';
    }

    // Real-time road distance & ETA:
    // 1. Prefer live road route distance & duration from /api/places/route when available
    // 2. Fall back to Haversine * 1.25 road factor with proper m/s -> km/h conversion
    //    (Geolocator reports position.speed in m/s; 1 m/s = 3.6 km/h)
    final double? driverLat = liveUpdate?.lat ?? captain?.currentLat;
    final double? driverLng = liveUpdate?.lng ?? captain?.currentLng;
    final bool hasDriverCoords =
        driverLat != null &&
        driverLng != null &&
        (driverLat != 0.0 || driverLng != 0.0);

    final double? liveSpeedKmh =
        (liveUpdate != null && liveUpdate.speed > 0)
            ? (liveUpdate.speed * 3.6)
            : null;

    double? liveDistKm;
    int? liveEtaMins;
    final double? routeDistKm = rideState.liveRouteDistanceKm;
    final int? routeDurMins = rideState.liveRouteDurationMinutes;

    if (hasDriverCoords) {
      final double targetLat = isInProgress ? ride.dropLat : ride.pickupLat;
      final double targetLng = isInProgress ? ride.dropLng : ride.pickupLng;
      if (targetLat != 0.0 || targetLng != 0.0) {
        final straightKm = _haversineKm(driverLat, driverLng, targetLat, targetLng);
        // Use actual road route distance if it is consistent with current GPS distance; otherwise straightKm * 1.25
        final estimatedRoadKm = (routeDistKm != null &&
                routeDistKm > 0 &&
                routeDistKm >= straightKm * 0.7 &&
                routeDistKm <= math.max(straightKm * 2.5, straightKm + 2.0))
            ? routeDistKm
            : (straightKm * 1.25);
        liveDistKm = estimatedRoadKm;

        if (routeDurMins != null &&
            routeDurMins > 0 &&
            routeDistKm != null &&
            estimatedRoadKm == routeDistKm) {
          liveEtaMins = math.max(1, routeDurMins);
        } else {
          // Clamp effective speed to realistic Indian city road speeds (20–45 km/h; default 26 km/h)
          // so brief stops / slow GPS readings never inflate 6.6 km into 49 mins.
          final double effectiveSpeedKmh = (liveSpeedKmh != null && liveSpeedKmh >= 15.0)
              ? liveSpeedKmh.clamp(20.0, 45.0)
              : 26.0;
          liveEtaMins = math.max(1, ((liveDistKm / effectiveSpeedKmh) * 60).round());
        }
      }
    }

    String badgeText = 'Live GPS';
    if (liveDistKm != null && liveEtaMins != null) {
      badgeText =
          '$liveEtaMins min away • ${liveDistKm.toStringAsFixed(1)} km';
    } else if (liveSpeedKmh != null && liveSpeedKmh > 1.0) {
      badgeText = '${liveSpeedKmh.toStringAsFixed(0)} km/h • Live';
    }
    Color badgeColor = AppColors.success;
    if (isInProgress) {
      badgeText = (liveDistKm != null && liveEtaMins != null)
          ? '$liveEtaMins min • ${liveDistKm.toStringAsFixed(1)} km left'
          : (liveSpeedKmh != null && liveSpeedKmh > 1.0
              ? 'Trip Active • ${liveSpeedKmh.toStringAsFixed(0)} km/h'
              : 'Trip Active 🟢');
      badgeColor = AppColors.primary;
    } else if (isArrived) {
      badgeText = 'Arrived 📍';
      badgeColor = Colors.orange.shade800;
    }

    final double displayFare = ride.fare > 0
        ? ride.fare
        : rideState.payableEstimate;
    final String paymentLabel = rideState.selectedPaymentMethod.toUpperCase();

    final otpCode = ride.otp ?? '';
    final showOtpInHeader = !isInProgress && !isSearching && otpCode.isNotEmpty;

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
      children: [
        // Drag Handle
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
        const Gap(12),

        // Header: Title, Live Status / ETA, and Top-Right OTP Badge
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    headerTitle,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Gap(3),
                  Row(
                    children: [
                      if (badgeText.isNotEmpty &&
                          !isInProgress &&
                          !isSearching) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: badgeColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const Gap(4),
                              Text(
                                badgeText,
                                style: TextStyle(
                                  color: badgeColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Gap(6),
                      ],
                      Flexible(
                        child: Text(
                          headerSubtitle,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Gap(10),
            if (showOtpInHeader)
              // Compact Top-Right Corner OTP PIN Badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.5),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      'START OTP',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    Text(
                      otpCode,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primaryDark,
                        letterSpacing: 2.0,
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: badgeColor.withValues(alpha: 0.25),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: badgeColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const Gap(5),
                    Text(
                      badgeText,
                      style: TextStyle(
                        color: badgeColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        if (isArrived) RiderWaitingBanner(rideId: ride.rideId),
        const Gap(10),

        // Always-Visible Trip Fare & Payment Summary Card (Searching / Accepted / Arrived / In-Progress)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.currency_rupee_rounded,
                  color: AppColors.primary,
                  size: 18,
                ),
              ),
              const Gap(10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Trip Fare',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const Gap(6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(color: const Color(0xFFBFDBFE)),
                          ),
                          child: Text(
                            paymentLabel,
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1D4ED8),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Gap(2),
                    Text(
                      ride.dropAddress.isNotEmpty
                          ? 'To: ${ride.dropAddress}'
                          : 'Estimated trip fare',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Gap(8),
              Text(
                '₹${displayFare.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const Gap(10),

        // Booked For Someone Else Banner (if applicable)
        if (ride.isForSomeoneElse) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.purple.shade50,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.purple.shade200),
            ),
            child: Row(
              children: [
                const Icon(Icons.people, color: Colors.purple, size: 22),
                const Gap(10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'BOOKED FOR SOMEONE ELSE',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple,
                        ),
                      ),
                      const Gap(2),
                      Text(
                        '${ride.passengerName ?? "Passenger"} (${ride.passengerPhone ?? ""})',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (ride.shareMessage != null || ride.publicTrackingUrl != null)
                  IconButton(
                    icon: const Icon(Icons.share, color: Colors.purple),
                    onPressed: () async {
                      final msg =
                          ride.shareMessage ??
                          'Track ride live: ${ride.publicTrackingUrl}';
                      final url =
                          'https://wa.me/?text=${Uri.encodeComponent(msg)}';
                      if (await canLaunchUrl(Uri.parse(url))) {
                        await launchUrl(Uri.parse(url));
                      } else {
                        if (context.mounted) {
                          AppSnackBar.showSuccess(
                            context,
                            title: 'Tracking Link',
                            message: ride.publicTrackingUrl ?? '',
                          );
                        }
                      }
                    },
                  ),
              ],
            ),
          ),
          const Gap(16),
        ],

        // Searching State
        if (isSearching) ...[
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withValues(alpha: 0.05),
                  AppColors.primary.withValues(alpha: 0.01),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                const CircularProgressIndicator(color: AppColors.primary),
                const Gap(16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ride #${ride.rideId}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Gap(4),
                      const Text(
                        'Broadcasting to nearby captains...',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ] else if (captain != null) ...[
          // Compact Driver & Vehicle Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Driver Avatar with Verified Checkmark Badge
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppColors.primary.withValues(alpha: 0.18),
                                AppColors.primary.withValues(alpha: 0.06),
                              ],
                            ),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.4),
                              width: 1.2,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              displayName.isNotEmpty
                                  ? displayName[0].toUpperCase()
                                  : 'C',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: -1,
                          right: -1,
                          child: Container(
                            padding: const EdgeInsets.all(1.5),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.verified,
                              size: 14,
                              color: Color(0xFF0284C7),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Gap(10),

                    // Driver Name, Rating & Model
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  displayName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    color: AppColors.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const Gap(6),
                              // Rating Badge
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF3C7),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: const Color(0xFFFDE68A),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.star_rounded,
                                      size: 12,
                                      color: Color(0xFFD97706),
                                    ),
                                    const Gap(2),
                                    Text(
                                      captain.rating.toString(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 11,
                                        color: Color(0xFF92400E),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Gap(2),
                          Text(
                            captain.vehicleModel.isNotEmpty
                                ? captain.vehicleModel
                                : 'Standard Ride',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const Gap(8),

                    // Vehicle Graphic Image
                    Image.asset(
                      _getVehicleImageAsset(
                        captain.vehicleModel.isNotEmpty
                            ? captain.vehicleModel
                            : ride.rideType.name,
                      ),
                      width: 52,
                      height: 36,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.directions_car,
                        size: 30,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const Gap(10),
                Divider(height: 1, color: Colors.grey.shade200),
                const Gap(8),

                // Authentic HSRP Car Registration Plate
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: const Color(0xFF0F172A),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 3,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 3,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E40AF),
                              borderRadius: BorderRadius.circular(2),
                            ),
                            child: const Text(
                              'IND',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 8,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const Gap(6),
                          Text(
                            displayPlate,
                            style: const TextStyle(
                              color: Color(0xFF0F172A),
                              fontWeight: FontWeight.w900,
                              fontSize: 12.5,
                              letterSpacing: 1.2,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.shield_outlined,
                          size: 13,
                          color: AppColors.success,
                        ),
                        const Gap(3),
                        Text(
                          'Verified Captain',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Gap(10),

          // Action Row: Call Driver, Message, Live SOS & Safety Toolkit
          Row(
            children: [
              // Call Driver Button
              Expanded(
                flex: 3,
                child: Material(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () async {
                      final phoneUrl = 'tel:${captain.phone}';
                      if (await canLaunchUrl(Uri.parse(phoneUrl))) {
                        await launchUrl(Uri.parse(phoneUrl));
                      } else {
                        if (context.mounted) {
                          AppSnackBar.showError(
                            context,
                            title: 'Error',
                            message: 'Could not launch dialer',
                          );
                        }
                      }
                    },
                    child: Container(
                      height: 38,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.35),
                          width: 1.1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(
                            Icons.phone_in_talk_rounded,
                            size: 15,
                            color: AppColors.primary,
                          ),
                          Gap(5),
                          Text(
                            'Call',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const Gap(8),

              // Message Driver Button
              Expanded(
                flex: 3,
                child: Consumer(
                  builder: (context, ref, _) {
                    final chatState = ref.watch(rideChatProvider(ride.rideId));
                    final unreadCount = chatState.unreadCount;

                    return Material(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => RideChatScreen(
                                rideId: ride.rideId,
                                driverName: captain.name.isNotEmpty
                                    ? captain.name
                                    : 'Captain',
                                driverPhone: captain.phone,
                                vehiclePlate: captain.vehicleNumber,
                                vehicleModel: captain.vehicleModel,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          height: 38,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFF86EFAC),
                              width: 1.1,
                            ),
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Icon(
                                    Icons.chat_bubble_rounded,
                                    size: 15,
                                    color: Color(0xFF16A34A),
                                  ),
                                  Gap(5),
                                  Text(
                                    'Chat',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                      color: Color(0xFF16A34A),
                                    ),
                                  ),
                                ],
                              ),
                              if (unreadCount > 0)
                                Positioned(
                                  top: 5,
                                  right: 8,
                                  child: Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: const BoxDecoration(
                                      color: AppColors.error,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      '$unreadCount',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const Gap(8),

              // Red SOS Emergency Button
              Material(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _handleTriggerSos(context, ride.rideId),
                  child: Container(
                    height: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFF87171),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(
                          Icons.emergency,
                          size: 15,
                          color: Color(0xFFDC2626),
                        ),
                        Gap(3),
                        Text(
                          'SOS',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            color: Color(0xFFDC2626),
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Gap(8),

              // Safety Toolkit Button
              Material(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const SafetyToolkitScreen(),
                      ),
                    );
                  },
                  child: Container(
                    height: 38,
                    width: 38,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFCBD5E1),
                        width: 1.1,
                      ),
                    ),
                    child: const Icon(
                      Icons.shield_outlined,
                      size: 16,
                      color: Color(0xFF475569),
                    ),
                  ),
                ),
              ),
            ],
          ),

          // Dynamic Card: Compact Destination Card if Trip in Progress
          if (isInProgress) ...[
            const Gap(10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF86EFAC), width: 1.1),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16A34A),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.navigation_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                  const Gap(10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'DESTINATION',
                          style: TextStyle(
                            fontSize: 9.5,
                            color: Color(0xFF15803D),
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const Gap(1),
                        Text(
                          ride.dropAddress.isNotEmpty
                              ? ride.dropAddress
                              : 'Drop-off Location',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],

        // Cancel Ride Button (Compact & Sleek)
        if (!isInProgress) ...[
          const Gap(10),
          Material(
            color: const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _isCancelling
                  ? null
                  : () async {
                      final currentContext = context;
                      final selectedReason = await CancelRideBottomSheet.show(
                        currentContext,
                        rideId: ride.rideId,
                      );
                      if (selectedReason == null) {
                        return; // Rider cancelled the dialog / tapped Don't Cancel
                      }

                      if (!mounted) return;
                      setState(() {
                        _isCancelling = true;
                      });

                      final success = await ref
                          .read(rideProvider.notifier)
                          .cancelActiveRide(
                            ride.rideId,
                            reason: selectedReason.label,
                            code: selectedReason.code,
                          );

                      if (mounted && currentContext.mounted) {
                        setState(() {
                          _isCancelling = false;
                        });
                        if (success) {
                          final serverMsg =
                              ref.read(rideProvider.notifier).lastCancelMessage;
                          AppSnackBar.showSuccess(
                            currentContext,
                            title: 'Ride Cancelled',
                            message: (serverMsg != null && serverMsg.isNotEmpty)
                                ? serverMsg
                                : 'Your ride has been cancelled successfully.',
                          );
                        } else {
                          AppSnackBar.showError(
                            currentContext,
                            title: 'Cancel Failed',
                            message: 'Could not cancel ride. Please try again.',
                          );
                        }
                      }
                    },
              child: Container(
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFFECACA),
                    width: 1.1,
                  ),
                ),
                child: Center(
                  child: _isCancelling
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.error,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(
                              Icons.close_rounded,
                              size: 15,
                              color: AppColors.error,
                            ),
                            Gap(6),
                            Text(
                              'Cancel Ride',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.error,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// Initial Bottom Sheet: Current location, Search Card & Recent Places
  Widget _buildLocationSelectionContent(
    BuildContext context,
    RideState rideState,
    ScrollController scrollController,
  ) {
    final recentPlacesAsync = ref.watch(recentPlacesProvider);
    final isPillLocationFetched =
        rideState.pickupLocation != null &&
        !rideState.isFetchingLocation &&
        rideState.pickupAddress != null &&
        rideState.pickupAddress!.trim().isNotEmpty &&
        rideState.pickupAddress != 'Fetching location...' &&
        rideState.pickupAddress != 'Fetching current location...' &&
        rideState.pickupAddress != 'Locating...';

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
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
        const PendingRidePaymentBanner(),

        // Quick Service Category Chips (Uber / Rapido Style)
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () {
                  ref.read(rideProvider.notifier).selectRideType(RideType.bike);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 8,
                  ),
                  decoration: BoxDecoration(
                    color: rideState.selectedRideType == RideType.bike
                        ? AppColors.primary.withValues(alpha: 0.08)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: rideState.selectedRideType == RideType.bike
                          ? AppColors.primary
                          : const Color(0xFFE2E8F0),
                      width: rideState.selectedRideType == RideType.bike
                          ? 1.8
                          : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Image.asset(
                        'assets/vehicle/bike.png',
                        width: 48,
                        height: 42,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.two_wheeler_rounded,
                          color: AppColors.primary,
                          size: 32,
                        ),
                      ),
                      const Gap(6),
                      Text(
                        'Bike',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: rideState.selectedRideType == RideType.bike
                              ? AppColors.primary
                              : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Gap(10),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  ref.read(rideProvider.notifier).selectRideType(RideType.auto);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 8,
                  ),
                  decoration: BoxDecoration(
                    color: rideState.selectedRideType == RideType.auto
                        ? AppColors.primary.withValues(alpha: 0.08)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: rideState.selectedRideType == RideType.auto
                          ? AppColors.primary
                          : const Color(0xFFE2E8F0),
                      width: rideState.selectedRideType == RideType.auto
                          ? 1.8
                          : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Image.asset(
                        'assets/vehicle/auto.png',
                        width: 48,
                        height: 42,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.electric_rickshaw_rounded,
                          color: Color(0xFFEA580C),
                          size: 32,
                        ),
                      ),
                      const Gap(6),
                      Text(
                        'Auto',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: rideState.selectedRideType == RideType.auto
                              ? AppColors.primary
                              : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Gap(10),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  ref.read(rideProvider.notifier).selectRideType(RideType.cab);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 8,
                  ),
                  decoration: BoxDecoration(
                    color: rideState.selectedRideType == RideType.cab
                        ? AppColors.primary.withValues(alpha: 0.08)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: rideState.selectedRideType == RideType.cab
                          ? AppColors.primary
                          : const Color(0xFFE2E8F0),
                      width: rideState.selectedRideType == RideType.cab
                          ? 1.8
                          : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Image.asset(
                        'assets/vehicle/car.png',
                        width: 48,
                        height: 42,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.local_taxi_rounded,
                          color: Color(0xFF2563EB),
                          size: 32,
                        ),
                      ),
                      const Gap(6),
                      Text(
                        'Cab',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: rideState.selectedRideType == RideType.cab
                              ? AppColors.primary
                              : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const Gap(14),

        // Current Location Pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: Color(0xFF16A34A),
                  shape: BoxShape.circle,
                ),
              ),
              const Gap(10),
              Expanded(
                child: !isPillLocationFetched
                    ? const Shimmer(
                        child: ShimmerBox(
                          width: double.infinity,
                          height: 14,
                          borderRadius: 4,
                        ),
                      )
                    : Text(
                        rideState.pickupAddress ?? '',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
              ),
              const Gap(6),
              GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const LocationSearchScreen(),
                    ),
                  );
                },
                child: const Text(
                  'Change',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const Gap(14),

        // Main Search Bar Trigger (Elevated with Gradient Glow)
        GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const LocationSearchScreen()),
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.35),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.search_rounded,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const Gap(12),
                const Expanded(
                  child: Text(
                    'Where do you want to go?',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primary, Color(0xFFF97316)],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Gap(20),

        // Recent Places List Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recent Destinations',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const LocationSearchScreen(),
                  ),
                );
              },
              child: const Text(
                'View All',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        const Gap(8),

        // Recent Places Async List
        recentPlacesAsync.when(
          data: (places) {
            if (places.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.history,
                      color: AppColors.textSecondary,
                      size: 20,
                    ),
                    Gap(12),
                    Text(
                      'No recent places yet. Search to get started!',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              );
            }
            return Column(
              children: places.take(3).map((place) {
                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: Colors.grey.shade200),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 2,
                    ),
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.background,
                      child: Icon(
                        Icons.location_on_outlined,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      place.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      place.subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () {
                      ref
                          .read(rideProvider.notifier)
                          .setDropLocation(
                            LatLng(place.lat, place.lng),
                            '${place.title}, ${place.subtitle}',
                          );
                    },
                  ),
                );
              }).toList(),
            );
          },
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            ),
          ),
          error: (_, _) => const SizedBox.shrink(),
        ),
        const Gap(16),

        // Promotional Banner Below Recent Destinations
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.asset(
            'assets/images/home_screen_banner.png',
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Center(
                child: Text(
                  'Special Ride Offers & Discounts',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Vehicle Selection Bottom Sheet (Bike, Auto, Cab)
  Widget _buildVehicleSelectionContent(
    BuildContext context,
    RideState rideState,
    ScrollController scrollController,
  ) {
    final estimates = rideState.fareEstimates;

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
        const PendingRidePaymentBanner(),

        // Route Summary Header
        Row(
          children: [
            const Icon(Icons.route, color: AppColors.primary, size: 22),
            const Gap(10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'To: ${rideState.dropAddress ?? "Selected Location"}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Gap(2),
                  Text(
                    'From: ${rideState.pickupAddress ?? "Pickup Location"}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        const Gap(16),

        // Available Vehicles List
        if (!rideState.isCalculatingFare &&
            estimates.isNotEmpty &&
            estimates.first.pendingCancellationDues > 0)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.receipt_long_rounded,
                  color: Color(0xFFB45309),
                  size: 18,
                ),
                const Gap(8),
                Expanded(
                  child: Text(
                    'Fares include ₹${estimates.first.pendingCancellationDues.toStringAsFixed(0)} pending cancellation fee.',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF92400E),
                    ),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const WalletScreen()),
                    );
                    if (mounted &&
                        rideState.pickupLocation != null &&
                        rideState.dropLocation != null) {
                      ref.read(rideProvider.notifier).calculateFare();
                    }
                  },
                  child: const Text(
                    'Pay Now',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (rideState.isCalculatingFare)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: Column(
                children: [
                  CircularProgressIndicator(),
                  Gap(12),
                  Text(
                    'Calculating fares & finding nearby captains...',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          )
        else if (estimates.isEmpty)
          const Center(child: Text('No vehicles available right now.'))
        else
          Column(
            children: estimates.map((estimate) {
              final isSelected =
                  rideState.selectedVehicleTypeId == estimate.vehicleTypeId;

              return GestureDetector(
                onTap: () {
                  ref
                      .read(rideProvider.notifier)
                      .selectVehicle(
                        estimate.vehicleTypeId ?? '',
                        estimate.rideType,
                        estimate.fare,
                      );
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: 0.08)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : Colors.grey.shade200,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Image.asset(
                        _getVehicleImageAsset(estimate.vehicleTypeName),
                        width: 50,
                        height: 50,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.directions_car,
                          size: 40,
                          color: AppColors.primary,
                        ),
                      ),
                      const Gap(16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  estimate.vehicleTypeName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const Gap(8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.background,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '${estimate.etaMinutes} min away',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Gap(4),
                            Text(
                              '${estimate.distanceKm.toStringAsFixed(1)} km • ${estimate.durationMinutes} min trip',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (estimate.pendingCancellationDues > 0) ...[
                              const Gap(2),
                              Text(
                                'Ride ₹${(estimate.rideFare ?? (estimate.fare - estimate.pendingCancellationDues)).toStringAsFixed(0)} + ₹${estimate.pendingCancellationDues.toStringAsFixed(0)} dues',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFB45309),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (rideState.appliedDiscount > 0) ...[
                            Text(
                              '₹${estimate.fare.toStringAsFixed(0)}',
                              style: const TextStyle(
                                decoration: TextDecoration.lineThrough,
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const Gap(2),
                            Text(
                              '₹${(estimate.fare - rideState.appliedDiscount).clamp(0, 999999).toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                                color: Colors.green,
                              ),
                            ),
                          ] else ...[
                            Text(
                              '₹${estimate.fare.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),

        const Gap(12),

        // Apply Promo Code Banner Button
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.green.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.green.shade300, width: 1.2),
          ),
          child: Row(
            children: [
              const Icon(Icons.local_offer, color: Colors.green, size: 20),
              const Gap(10),
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    final appliedCode = await PromoOffersScreen.show(
                      context,
                      currentFare: rideState.estimatedFare,
                      vehicleType: rideState.selectedRideType.name,
                    );
                    if (appliedCode != null && appliedCode.isNotEmpty) {
                      final repo = ref.read(rideRepositoryProvider);
                      final valRes = await repo.validatePromoCode(
                        code: appliedCode,
                        fareAmount: rideState.estimatedFare,
                        vehicleType: rideState.selectedRideType.name,
                      );
                      if (!valRes.isSuccess || valRes.data == null) {
                        if (context.mounted) {
                          AppSnackBar.showError(
                            context,
                            title: 'Promo Not Applicable',
                            message: valRes.message?.isNotEmpty == true
                                ? valRes.message!
                                : 'Could not apply promo code $appliedCode.',
                          );
                        }
                        return;
                      }
                      final discount = valRes.data!.discountApplied;

                      ref
                          .read(rideProvider.notifier)
                          .setPromoCode(appliedCode, discount: discount);
                      if (context.mounted) {
                        AppSnackBar.showSuccess(
                          context,
                          title: 'Promo Applied',
                          message:
                              'Promo code $appliedCode applied successfully. You save ₹${discount.toInt()}!',
                        );
                      }
                    }
                  },
                  child: Text(
                    rideState.promoCode != null &&
                            rideState.promoCode!.isNotEmpty
                        ? 'Promo Applied: ${rideState.promoCode}'
                        : 'Apply Promo Code / Offers',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color:
                          rideState.promoCode != null &&
                              rideState.promoCode!.isNotEmpty
                          ? Colors.green.shade800
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              if (rideState.promoCode != null &&
                  rideState.promoCode!.isNotEmpty)
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: const Size(40, 20),
                  ),
                  onPressed: () {
                    ref
                        .read(rideProvider.notifier)
                        .setPromoCode(null, discount: 0.0);
                    AppSnackBar.showSuccess(
                      context,
                      title: 'Promo Removed',
                      message: 'Promo code removed.',
                    );
                  },
                  child: const Text(
                    'Remove',
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                )
              else
                IconButton(
                  icon: const Icon(
                    Icons.arrow_forward_ios,
                    size: 14,
                    color: Colors.grey,
                  ),
                  onPressed: () async {
                    final appliedCode = await PromoOffersScreen.show(
                      context,
                      currentFare: rideState.estimatedFare,
                      vehicleType: rideState.selectedRideType.name,
                    );
                    if (appliedCode != null && appliedCode.isNotEmpty) {
                      final repo = ref.read(rideRepositoryProvider);
                      final valRes = await repo.validatePromoCode(
                        code: appliedCode,
                        fareAmount: rideState.estimatedFare,
                        vehicleType: rideState.selectedRideType.name,
                      );
                      if (!valRes.isSuccess || valRes.data == null) {
                        if (context.mounted) {
                          AppSnackBar.showError(
                            context,
                            title: 'Promo Not Applicable',
                            message: valRes.message?.isNotEmpty == true
                                ? valRes.message!
                                : 'Could not apply promo code $appliedCode.',
                          );
                        }
                        return;
                      }
                      final discount = valRes.data!.discountApplied;

                      ref
                          .read(rideProvider.notifier)
                          .setPromoCode(appliedCode, discount: discount);
                      if (context.mounted) {
                        AppSnackBar.showSuccess(
                          context,
                          title: 'Promo Applied',
                          message:
                              'Promo code $appliedCode applied successfully. You save ₹${discount.toInt()}!',
                        );
                      }
                    }
                  },
                ),
            ],
          ),
        ),
        const Gap(12),

        // Selected Favorite Captain Banner (if active)
        Builder(
          builder: (context) {
            final selectedFavorite = ref.watch(selectedFavoriteDriverProvider);
            if (selectedFavorite == null) return const SizedBox.shrink();
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.amber.shade300),
              ),
              child: Row(
                children: [
                  const Icon(Icons.star, color: Colors.amber, size: 20),
                  const Gap(8),
                  Expanded(
                    child: Text(
                      'Preferred Captain: ${selectedFavorite.fullName} (${selectedFavorite.vehicleType})',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.amber.shade900,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () {
                      ref.read(selectedFavoriteDriverProvider.notifier).state =
                          null;
                    },
                  ),
                ],
              ),
            );
          },
        ),

        const Gap(16),

        // Confirm Booking Button
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 2,
            ),
            onPressed: rideState.isBooking
                ? null
                : () async {
                    final pending = ref.read(pendingRidePaymentProvider);
                    if (pending != null) {
                      await showPendingRidePayment(context, ref, pending);
                      return;
                    }
                    final selectedFavoriteDriver = ref.read(
                      selectedFavoriteDriverProvider,
                    );
                    final success = await ref
                        .read(rideProvider.notifier)
                        .bookRide(
                          favoriteDriverId: selectedFavoriteDriver?.driverId,
                        );
                    if (context.mounted && !success) {
                      // The dashboard shows the payment screen when a previous ride turns out to be unpaid
                      if (ref.read(pendingRidePaymentProvider) != null) return;
                      AppSnackBar.showError(
                        context,
                        title: 'Booking Failed',
                        message:
                            ref.read(rideProvider).errorMessage ??
                            'Failed to book ride. Please try again.',
                      );
                    } else if (success) {
                      ref.read(selectedFavoriteDriverProvider.notifier).state =
                          null;
                    }
                  },
            child: rideState.isBooking
                ? const CircularProgressIndicator(color: Colors.white)
                : Text(
                    'Book ${rideState.selectedRideType.name.toUpperCase()} (₹${rideState.appliedDiscount > 0 ? (rideState.estimatedFare - rideState.appliedDiscount).clamp(0, 999999).toStringAsFixed(0) : rideState.estimatedFare.toStringAsFixed(0)})',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
