import 'dart:async';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/network/api_response.dart';
import '../../../core/services/socket_service.dart';
import '../../../core/utils/polyline_route_tracker.dart';
import '../data/models/ride_models.dart';
import '../data/repositories/ride_repository.dart';
import 'wallet_provider.dart';
import 'pending_ride_payment_provider.dart';

enum RideType { bike, auto, cab }

class RideState {
  final LatLng? pickupLocation;
  final LatLng? dropLocation;
  final String? pickupAddress;
  final String? dropAddress;
  final RideType selectedRideType;
  final String? selectedVehicleTypeId;
  final String? promoCode;
  final double appliedDiscount;
  final double estimatedFare;
  final List<FareEstimateModel> fareEstimates;
  final List<LocationSuggestionModel> locationSuggestions;
  final List<LatLng> polylinePoints;
  final List<NearbyDriverModel> nearbyDrivers;
  final RideModel? currentRide;
  final RideModel? completedRide;
  final DriverLocationUpdate? liveDriverLocation;
  final double? liveRouteDistanceKm;
  final int? liveRouteDurationMinutes;
  final String selectedPaymentMethod;
  final bool isBookingForSomeoneElse;
  final String? passengerName;
  final String? passengerPhone;
  final String? passengerRelation;
  final List<SavedPassengerModel> savedPassengers;
  final bool isFetchingLocation;
  final bool isSearchingLocation;
  final bool isCalculatingFare;
  final bool isBooking;
  final String? errorMessage;

  const RideState({
    this.pickupLocation,
    this.dropLocation,
    this.pickupAddress,
    this.dropAddress,
    this.selectedRideType = RideType.bike,
    this.selectedVehicleTypeId,
    this.promoCode,
    this.appliedDiscount = 0.0,
    this.estimatedFare = 0.0,
    this.fareEstimates = const [],
    this.locationSuggestions = const [],
    this.polylinePoints = const [],
    this.nearbyDrivers = const [],
    this.currentRide,
    this.completedRide,
    this.liveDriverLocation,
    this.liveRouteDistanceKm,
    this.liveRouteDurationMinutes,
    this.selectedPaymentMethod = 'cash',
    this.isBookingForSomeoneElse = false,
    this.passengerName,
    this.passengerPhone,
    this.passengerRelation = 'Friend',
    this.savedPassengers = const [],
    this.isFetchingLocation = true,
    this.isSearchingLocation = false,
    this.isCalculatingFare = false,
    this.isBooking = false,
    this.errorMessage,
  });

  /// Estimated fare after promo / coupon. Use this (not [estimatedFare]) as fallback for a booked ride:
  /// a ₹0 fare is valid when a coupon covers the whole ride.
  double get payableEstimate =>
      (estimatedFare - appliedDiscount).clamp(0.0, double.infinity).toDouble();

  RideState copyWith({
    LatLng? pickupLocation,
    LatLng? dropLocation,
    bool clearDropLocation = false,
    String? pickupAddress,
    String? dropAddress,
    RideType? selectedRideType,
    String? selectedVehicleTypeId,
    bool clearSelectedVehicleTypeId = false,
    String? promoCode,
    bool clearPromo = false,
    double? appliedDiscount,
    double? estimatedFare,
    List<FareEstimateModel>? fareEstimates,
    List<LocationSuggestionModel>? locationSuggestions,
    List<LatLng>? polylinePoints,
    List<NearbyDriverModel>? nearbyDrivers,
    RideModel? currentRide,
    bool clearCurrentRide = false,
    RideModel? completedRide,
    bool clearCompletedRide = false,
    DriverLocationUpdate? liveDriverLocation,
    bool clearLiveDriverLocation = false,
    double? liveRouteDistanceKm,
    int? liveRouteDurationMinutes,
    String? selectedPaymentMethod,
    bool? isBookingForSomeoneElse,
    String? passengerName,
    String? passengerPhone,
    String? passengerRelation,
    bool clearPassenger = false,
    List<SavedPassengerModel>? savedPassengers,
    bool? isFetchingLocation,
    bool? isSearchingLocation,
    bool? isCalculatingFare,
    bool? isBooking,
    String? errorMessage,
    bool clearError = false,
  }) {
    return RideState(
      pickupLocation: pickupLocation ?? this.pickupLocation,
      dropLocation: clearDropLocation
          ? null
          : (dropLocation ?? this.dropLocation),
      pickupAddress: pickupAddress ?? this.pickupAddress,
      dropAddress: clearDropLocation ? null : (dropAddress ?? this.dropAddress),
      selectedRideType: selectedRideType ?? this.selectedRideType,
      selectedVehicleTypeId: (clearCurrentRide || clearSelectedVehicleTypeId)
          ? null
          : (selectedVehicleTypeId ?? this.selectedVehicleTypeId),
      promoCode: clearPromo ? null : (promoCode ?? this.promoCode),
      appliedDiscount: clearPromo
          ? 0.0
          : (appliedDiscount ?? this.appliedDiscount),
      estimatedFare: estimatedFare ?? this.estimatedFare,
      fareEstimates: fareEstimates ?? this.fareEstimates,
      locationSuggestions: locationSuggestions ?? this.locationSuggestions,
      polylinePoints: clearDropLocation
          ? []
          : (polylinePoints ?? this.polylinePoints),
      nearbyDrivers: nearbyDrivers ?? this.nearbyDrivers,
      currentRide: clearCurrentRide ? null : (currentRide ?? this.currentRide),
      completedRide: clearCompletedRide
          ? null
          : (completedRide ?? this.completedRide),
      liveDriverLocation: clearLiveDriverLocation
          ? null
          : (liveDriverLocation ?? this.liveDriverLocation),
      liveRouteDistanceKm: (clearCurrentRide || clearLiveDriverLocation)
          ? null
          : (liveRouteDistanceKm ?? this.liveRouteDistanceKm),
      liveRouteDurationMinutes: (clearCurrentRide || clearLiveDriverLocation)
          ? null
          : (liveRouteDurationMinutes ?? this.liveRouteDurationMinutes),
      selectedPaymentMethod:
          selectedPaymentMethod ?? this.selectedPaymentMethod,
      isBookingForSomeoneElse:
          isBookingForSomeoneElse ?? this.isBookingForSomeoneElse,
      passengerName: clearPassenger
          ? null
          : (passengerName ?? this.passengerName),
      passengerPhone: clearPassenger
          ? null
          : (passengerPhone ?? this.passengerPhone),
      passengerRelation: clearPassenger
          ? 'Friend'
          : (passengerRelation ?? this.passengerRelation),
      savedPassengers: savedPassengers ?? this.savedPassengers,
      isFetchingLocation: isFetchingLocation ?? this.isFetchingLocation,
      isSearchingLocation: isSearchingLocation ?? this.isSearchingLocation,
      isCalculatingFare: isCalculatingFare ?? this.isCalculatingFare,
      isBooking: isBooking ?? this.isBooking,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final rideHistoryProvider = FutureProvider.family<RideHistoryResponse, String>((
  ref,
  type,
) async {
  final repo = ref.watch(rideRepositoryProvider);
  final response = await repo.getRideHistory(type: type);
  if (response.isSuccess && response.data != null) {
    return response.data!;
  }
  return RideHistoryResponse(
    rides: [],
    totalRides: 0,
    currentPage: 1,
    totalPages: 1,
    limit: 10,
  );
});

class RideNotifier extends StateNotifier<RideState> {
  final RideRepository _rideRepository;
  final SocketService _socketService;
  final Ref _ref;
  StreamSubscription? _locationSubscription;
  StreamSubscription? _statusSubscription;
  StreamSubscription? _routeSubscription;
  final Set<String> _handledCompletedRideIds = {};
  int _nearbyDriversRequestSeq = 0;

  // Locked single-route tracker (matches Driver App polyline 1:1 with zero flicker)
  List<LatLng> _lockedRoutePoints = const [];
  String? _lockedRouteRideId;
  RideStatus? _lockedRouteStatus;
  String? _lockedRouteSignature;
  int _lockedRouteSnapIndex = 0;
  int _consecutiveOffRouteCount = 0;
  DateTime? _lastRerouteAt;
  bool _isFetchingRoute = false;

  void _resetLockedRoute() {
    _lockedRoutePoints = const [];
    _lockedRouteRideId = null;
    _lockedRouteStatus = null;
    _lockedRouteSignature = null;
    _lockedRouteSnapIndex = 0;
    _consecutiveOffRouteCount = 0;
    _lastRerouteAt = null;
  }

  String _routeSignature(List<LatLng> pts) {
    if (pts.isEmpty) return '';
    final first = pts.first;
    final mid = pts[pts.length ~/ 2];
    final last = pts.last;
    return '${pts.length}:${first.latitude.toStringAsFixed(4)},${first.longitude.toStringAsFixed(4)}:${mid.latitude.toStringAsFixed(4)},${mid.longitude.toStringAsFixed(4)}:${last.latitude.toStringAsFixed(4)},${last.longitude.toStringAsFixed(4)}';
  }

  void _lockRoutePoints(
    String rideId,
    RideStatus status,
    List<LatLng> points, {
    double? distanceKm,
    int? durationMinutes,
    LatLng? currentDriverPos,
  }) {
    if (points.length < 2) return;
    _lockedRouteRideId = rideId;
    _lockedRouteStatus = status;
    _lockedRoutePoints = List<LatLng>.unmodifiable(points);
    _lockedRouteSignature = _routeSignature(points);
    _lockedRouteSnapIndex = 0;
    _consecutiveOffRouteCount = 0;

    List<LatLng> displayPoints = points;
    double? remDistKm = (distanceKm != null && distanceKm > 0) ? distanceKm : state.liveRouteDistanceKm;
    int? remDurMins = (durationMinutes != null && durationMinutes > 0) ? durationMinutes : state.liveRouteDurationMinutes;

    if (currentDriverPos != null &&
        (currentDriverPos.latitude != 0.0 || currentDriverPos.longitude != 0.0)) {
      final snap = PolylineRouteTracker.evaluate(_lockedRoutePoints, currentDriverPos);
      if (snap != null && snap.offRouteMeters <= PolylineRouteTracker.offRouteThresholdMeters) {
        _lockedRouteSnapIndex = snap.segmentIndex;
        displayPoints = snap.trimmedPoints;
        if (snap.remainingDistanceKm > 0) {
          remDistKm = double.parse(snap.remainingDistanceKm.toStringAsFixed(2));
        }
      }
    }

    if (mounted) {
      state = state.copyWith(
        polylinePoints: displayPoints,
        liveRouteDistanceKm: remDistKm,
        liveRouteDurationMinutes: remDurMins,
      );
    }
  }

  RideNotifier(this._rideRepository, this._socketService, this._ref)
    : super(const RideState()) {
    _initSocketListeners();
    checkActiveRideOnStartup();
  }

  void _invalidateRideHistory() {
    _ref.invalidate(rideHistoryProvider('complete'));
    _ref.invalidate(rideHistoryProvider('cancel'));
    _ref.invalidate(rideHistoryProvider('all'));
  }

  void _initSocketListeners() {
    // 0. Canonical Locked Route Updates from Backend / Driver App (keeps both apps showing the EXACT same single polyline)
    _routeSubscription = _socketService.routeUpdates.listen((data) {
      final current = state.currentRide;
      if (current == null) return;
      final incomingRideId = data['rideId']?.toString() ?? data['id']?.toString() ?? '';
      if (incomingRideId.isNotEmpty && incomingRideId != current.rideId) return;

      final poly = data['polyline']?.toString() ?? '';
      if (poly.isEmpty) return;

      try {
        final decodedRaw = PolylinePoints().decodePolyline(poly);
        if (decodedRaw.length < 2) return;
        final decoded = decodedRaw.map((p) => LatLng(p.latitude, p.longitude)).toList();
        final distKm = (data['distanceKm'] as num?)?.toDouble();
        final durMins = (data['durationMinutes'] as num?)?.toInt();
        final liveLoc = state.liveDriverLocation;
        final driverPos = (liveLoc != null && (liveLoc.lat != 0.0 || liveLoc.lng != 0.0))
            ? LatLng(liveLoc.lat, liveLoc.lng)
            : null;

        _lockRoutePoints(
          current.rideId,
          current.status,
          decoded,
          distanceKm: distKm,
          durationMinutes: durMins,
          currentDriverPos: driverPos,
        );
      } catch (_) {}
    });

    _locationSubscription = _socketService.locationUpdates.listen((data) {
      print('📍 [RideNotifier] Live driver location update: $data');
      final locationUpdate = DriverLocationUpdate.fromJson(data);

      CaptainModel? updatedCaptain = state.currentRide?.captain;
      if (updatedCaptain != null) {
        final existingName = updatedCaptain.name.trim();
        final hasValidExistingName = existingName.isNotEmpty &&
            existingName.toLowerCase() != 'captain' &&
            existingName.toLowerCase() != 'driver' &&
            existingName.toLowerCase() != 'user';

        final incomingName = locationUpdate.driverName?.trim();
        final hasValidIncomingName = incomingName != null &&
            incomingName.isNotEmpty &&
            incomingName.toLowerCase() != 'captain' &&
            incomingName.toLowerCase() != 'driver' &&
            incomingName.toLowerCase() != 'user';

        final resolvedName = hasValidExistingName
            ? existingName
            : (hasValidIncomingName
                ? incomingName
                : (existingName.isNotEmpty ? existingName : 'Captain'));

        final existingPlate = updatedCaptain.vehicleNumber.trim();
        final hasValidExistingPlate = existingPlate.isNotEmpty &&
            existingPlate.toUpperCase() != 'UNKNOWN';

        final incomingPlate = locationUpdate.plateNumber?.trim();
        final hasValidIncomingPlate = incomingPlate != null &&
            incomingPlate.isNotEmpty &&
            incomingPlate.toUpperCase() != 'UNKNOWN';

        final resolvedPlate = hasValidExistingPlate
            ? existingPlate
            : (hasValidIncomingPlate ? incomingPlate : existingPlate);

        updatedCaptain = CaptainModel(
          id: updatedCaptain.id.isNotEmpty
              ? updatedCaptain.id
              : locationUpdate.driverId,
          name: resolvedName,
          phone: updatedCaptain.phone,
          rating: updatedCaptain.rating,
          vehicleNumber: resolvedPlate,
          vehicleModel: updatedCaptain.vehicleModel.isNotEmpty
              ? updatedCaptain.vehicleModel
              : locationUpdate.vehicleType,
          currentLat: locationUpdate.lat,
          currentLng: locationUpdate.lng,
        );
      } else {
        final incomingName = locationUpdate.driverName?.trim();
        final hasValidIncomingName = incomingName != null &&
            incomingName.isNotEmpty &&
            incomingName.toLowerCase() != 'captain' &&
            incomingName.toLowerCase() != 'driver' &&
            incomingName.toLowerCase() != 'user';

        final incomingPlate = locationUpdate.plateNumber?.trim();
        final hasValidIncomingPlate = incomingPlate != null &&
            incomingPlate.isNotEmpty &&
            incomingPlate.toUpperCase() != 'UNKNOWN';

        updatedCaptain = CaptainModel(
          id: locationUpdate.driverId,
          name: hasValidIncomingName ? incomingName : 'Captain',
          phone: '',
          rating: 4.8,
          vehicleNumber: hasValidIncomingPlate ? incomingPlate : '',
          vehicleModel: locationUpdate.vehicleType,
          currentLat: locationUpdate.lat,
          currentLng: locationUpdate.lng,
        );
      }

      RideModel? updatedRide = state.currentRide;
      if (updatedRide != null) {
        updatedRide = RideModel(
          rideId: updatedRide.rideId,
          status: updatedRide.status,
          pickupAddress: updatedRide.pickupAddress,
          pickupLat: updatedRide.pickupLat,
          pickupLng: updatedRide.pickupLng,
          dropAddress: updatedRide.dropAddress,
          dropLat: updatedRide.dropLat,
          dropLng: updatedRide.dropLng,
          rideType: updatedRide.rideType,
          fare: updatedRide.fare,
          otp: updatedRide.otp,
          captain: updatedCaptain,
          routePoints: updatedRide.routePoints,
          createdAt: updatedRide.createdAt,
        );
      }

      state = state.copyWith(
        liveDriverLocation: locationUpdate,
        currentRide: updatedRide,
      );
      if (updatedRide != null && locationUpdate.lat != 0.0 && locationUpdate.lng != 0.0) {
        _maybeRefreshLiveRoute(
          updatedRide,
          LatLng(locationUpdate.lat, locationUpdate.lng),
        );
      }
    });

    _statusSubscription = _socketService.rideStatusUpdates.listen((data) {
      print('🔄 [RideNotifier] Ride status update: $data');
      final rideId =
          data['rideId']?.toString() ??
          data['id']?.toString() ??
          state.currentRide?.rideId ??
          '';

      final rideData = data['ride'] is Map<String, dynamic>
          ? data['ride'] as Map<String, dynamic>
          : (data['data'] is Map<String, dynamic>
                ? data['data'] as Map<String, dynamic>
                : data);

      final rawStatus =
          rideData['status']?.toString() ??
          rideData['step']?.toString() ??
          rideData['state']?.toString() ??
          rideData['ride_status']?.toString() ??
          data['status']?.toString() ??
          data['step']?.toString() ??
          data['state']?.toString() ??
          data['event']?.toString() ??
          data['type']?.toString();
      final otpCode =
          rideData['otp']?.toString() ??
          rideData['otp_code']?.toString() ??
          data['otp']?.toString() ??
          data['otp_code']?.toString();

      final parsedStatus = parseRideStatus(rawStatus);

      // Guard: ignore events meant for a different ride
      if (state.currentRide != null &&
          rideId.isNotEmpty &&
          state.currentRide!.rideId.isNotEmpty &&
          rideId != state.currentRide!.rideId) {
        print(
          "⚠️ [RideNotifier] Status update for $rideId ignored because active ride is ${state.currentRide!.rideId}",
        );
        return;
      }

      if (parsedStatus == RideStatus.completed) {
        _socketService.leaveRide(rideId);
        stopActiveRidePolling();
        _invalidateRideHistory();
        if (_handledCompletedRideIds.contains(rideId)) {
          print(
            '⚠️ [Socket] Completion for $rideId already handled. Ignoring repeat trigger.',
          );
          state = state.copyWith(clearCurrentRide: true);
          return;
        }
        _handledCompletedRideIds.add(rideId);
        print(
          '🎉 [Socket] Ride completed! Setting completedRide & clearing currentRide.',
        );
        final completedModel =
            state.currentRide ??
            RideModel(
              rideId: rideId,
              status: RideStatus.completed,
              pickupAddress: state.pickupAddress ?? '',
              pickupLat: state.pickupLocation?.latitude ?? 0,
              pickupLng: state.pickupLocation?.longitude ?? 0,
              dropAddress: state.dropAddress ?? '',
              dropLat: state.dropLocation?.latitude ?? 0,
              dropLng: state.dropLocation?.longitude ?? 0,
              rideType: state.selectedRideType,
              fare: state.payableEstimate,
            );
        state = state.copyWith(
          clearCurrentRide: true,
          completedRide: completedModel,
          clearDropLocation: true,
          clearPromo: true,
          clearLiveDriverLocation: true,
          fareEstimates: [],
          nearbyDrivers: [],
          polylinePoints: [],
        );
      } else if (parsedStatus == RideStatus.cancelled) {
        print('❌ [Socket] Ride cancelled! Clearing state.');
        _socketService.leaveRide(rideId);
        stopActiveRidePolling();
        _invalidateRideHistory();
        state = state.copyWith(
          clearCurrentRide: true,
          clearDropLocation: true,
          clearPromo: true,
          clearLiveDriverLocation: true,
          fareEstimates: [],
          nearbyDrivers: [],
          polylinePoints: [],
        );
      } else {
        if (state.currentRide != null) {
          final existing = state.currentRide!;
          final rawIncomingFare =
              rideData['finalFare'] ??
              rideData['final_fare'] ??
              rideData['total_fare'] ??
              rideData['actual_fare'] ??
              rideData['fare'] ??
              data['finalFare'] ??
              data['fare'];
          final parsedIncomingFare = rawIncomingFare is num
              ? rawIncomingFare.toDouble()
              : double.tryParse(rawIncomingFare?.toString() ?? '');
          final resolvedFare =
              (parsedIncomingFare != null && parsedIncomingFare > 0)
                  ? parsedIncomingFare
                  : (existing.fare > 0 ? existing.fare : state.payableEstimate);

          final updatedRide = RideModel(
            rideId: existing.rideId,
            status: parsedStatus,
            pickupAddress: existing.pickupAddress,
            pickupLat: existing.pickupLat,
            pickupLng: existing.pickupLng,
            dropAddress: existing.dropAddress,
            dropLat: existing.dropLat,
            dropLng: existing.dropLng,
            rideType: existing.rideType,
            fare: resolvedFare,
            otp: otpCode ?? existing.otp,
            captain: existing.captain,
            routePoints: existing.routePoints,
            createdAt: existing.createdAt,
            isForSomeoneElse: existing.isForSomeoneElse,
            passengerName: existing.passengerName,
            passengerPhone: existing.passengerPhone,
            passengerRelation: existing.passengerRelation,
            publicTrackingUrl: existing.publicTrackingUrl,
            shareMessage: existing.shareMessage,
          );
          state = state.copyWith(currentRide: updatedRide);
          if (parsedStatus == RideStatus.accepted ||
              parsedStatus == RideStatus.arrived) {
            fetchDriverProfile(rideId);
            if ((updatedRide.otp ?? '').isEmpty) {
              refreshRideOtp(rideId);
            }
          }
          if (parsedStatus != existing.status &&
              (parsedStatus == RideStatus.accepted ||
                  parsedStatus == RideStatus.inProgress)) {
            final livePos = state.liveDriverLocation != null
                ? LatLng(
                    state.liveDriverLocation!.lat,
                    state.liveDriverLocation!.lng,
                  )
                : (updatedRide.captain?.currentLat != null &&
                          updatedRide.captain?.currentLng != null
                      ? LatLng(
                          updatedRide.captain!.currentLat!,
                          updatedRide.captain!.currentLng!,
                        )
                      : null);
            fetchRouteForActiveRide(updatedRide, driverPos: livePos);
          }
        }
      }
    });
  }

  /// Fetch the start-ride OTP from the server (GET /api/rider/rides/:id/otp) when an event arrived without it
  Future<void> refreshRideOtp(String rideId) async {
    final res = await _rideRepository.getRideOtp(rideId);
    final otp = res.data ?? '';
    final current = state.currentRide;
    if (!res.isSuccess || otp.isEmpty || current == null || current.rideId != rideId) return;
    state = state.copyWith(
      currentRide: RideModel(
        rideId: current.rideId,
        status: current.status,
        pickupAddress: current.pickupAddress,
        pickupLat: current.pickupLat,
        pickupLng: current.pickupLng,
        dropAddress: current.dropAddress,
        dropLat: current.dropLat,
        dropLng: current.dropLng,
        rideType: current.rideType,
        fare: current.fare,
        otp: otp,
        captain: current.captain,
        routePoints: current.routePoints,
        createdAt: current.createdAt,
      ),
    );
  }

  Future<void> checkActiveRideOnStartup() async {
    print('🚀 [Startup Check] Checking if active ride exists...');
    final response = await _rideRepository.getActiveRide();
    if (response.isSuccess && response.data != null) {
      final ride = response.data!;
      print(
        '🚀 [Startup Check] Found active ride: #${ride.rideId}, status: ${ride.status}',
      );
      if (ride.status == RideStatus.completed ||
          ride.status == RideStatus.cancelled) {
        if (ride.status == RideStatus.completed) {
          _handledCompletedRideIds.add(ride.rideId);
        }
        state = state.copyWith(
          clearCurrentRide: true,
          clearDropLocation: true,
          clearPromo: true,
          clearLiveDriverLocation: true,
          fareEstimates: [],
          polylinePoints: [],
        );
        if (state.pickupLocation != null && state.nearbyDrivers.isEmpty) {
          unawaited(fetchNearbyDrivers());
        }
      } else {
        final restoredDriverLoc = (ride.captain?.currentLat != null &&
                ride.captain?.currentLng != null)
            ? DriverLocationUpdate(
                rideId: ride.rideId,
                driverId: ride.captain!.id,
                driverName: ride.captain!.name,
                lat: ride.captain!.currentLat!,
                lng: ride.captain!.currentLng!,
                vehicleType: ride.rideType.name,
                plateNumber: ride.captain!.vehicleNumber,
              )
            : state.liveDriverLocation;
        final restoredPolyline = ride.routePoints.length > 2
            ? ride.routePoints
            : state.polylinePoints;

        state = state.copyWith(
          currentRide: ride,
          polylinePoints: restoredPolyline,
          liveDriverLocation: restoredDriverLoc,
        );
        _socketService.joinRide(ride.rideId);
        startActiveRidePolling();
        if (state.polylinePoints.length <= 2) {
          fetchRouteForActiveRide(ride);
        }
        if ((ride.captain == null ||
                ride.captain!.name == 'Captain' ||
                ride.captain!.name.toLowerCase() == 'user' ||
                ride.captain!.name.toLowerCase() == 'driver') &&
            (ride.status == RideStatus.accepted ||
                ride.status == RideStatus.arrived ||
                ride.status == RideStatus.inProgress)) {
          fetchDriverProfile(ride.rideId);
        }
      }
    } else {
      print('🚀 [Startup Check] No active ride found on startup.');
      state = state.copyWith(
        clearCurrentRide: true,
        clearDropLocation: true,
        clearPromo: true,
        clearLiveDriverLocation: true,
        fareEstimates: [],
        polylinePoints: [],
      );
      if (state.pickupLocation != null && state.nearbyDrivers.isEmpty) {
        unawaited(fetchNearbyDrivers());
      }
    }
  }

  void setFetchingLocation(bool isFetching) {
    state = state.copyWith(isFetchingLocation: isFetching);
  }

  void setPickupLocation(LatLng location, String address) {
    state = state.copyWith(
      pickupLocation: location,
      pickupAddress: address,
      isFetchingLocation: false,
    );
    if (state.dropLocation != null) {
      calculateFare();
    } else {
      fetchNearbyDrivers(location: location);
    }
  }

  /// Fetch nearby online drivers around pickup (filtered by vehicleTypeId when selected).
  Future<void> fetchNearbyDrivers({
    LatLng? location,
    String? vehicleTypeId,
  }) async {
    final targetLocation = location ?? state.pickupLocation;
    if (targetLocation == null || state.currentRide != null) return;

    final requestSeq = ++_nearbyDriversRequestSeq;
    final effectiveVehicleTypeId = vehicleTypeId ?? state.selectedVehicleTypeId;

    try {
      final response = await _rideRepository.getNearbyDrivers(
        NearbyDriversRequest(
          lat: targetLocation.latitude,
          lng: targetLocation.longitude,
          vehicleTypeId: effectiveVehicleTypeId,
        ),
      );

      if (!mounted ||
          requestSeq != _nearbyDriversRequestSeq ||
          state.currentRide != null) {
        return;
      }

      if (response.isSuccess && response.data != null) {
        state = state.copyWith(nearbyDrivers: response.data!);
      }
    } catch (_) {}
  }

  /// Reverse geocodes coordinates and updates pickup location & detailed address
  Future<void> updatePickupFromCoordinates(LatLng location) async {
    state = state.copyWith(pickupLocation: location, isFetchingLocation: true);
    unawaited(fetchNearbyDrivers(location: location));
    try {
      final placemarks = await placemarkFromCoordinates(
        location.latitude,
        location.longitude,
      );
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final List<String> addressComponents = [];

        if (place.street != null &&
            place.street!.isNotEmpty &&
            place.street != place.name) {
          addressComponents.add(place.street!);
        } else if (place.name != null && place.name!.isNotEmpty) {
          addressComponents.add(place.name!);
        }

        if (place.subLocality != null &&
            place.subLocality!.isNotEmpty &&
            !addressComponents.contains(place.subLocality)) {
          addressComponents.add(place.subLocality!);
        }

        if (place.locality != null &&
            place.locality!.isNotEmpty &&
            !addressComponents.contains(place.locality)) {
          addressComponents.add(place.locality!);
        }

        if (place.subAdministrativeArea != null &&
            place.subAdministrativeArea!.isNotEmpty &&
            !addressComponents.contains(place.subAdministrativeArea)) {
          addressComponents.add(place.subAdministrativeArea!);
        }

        if (place.administrativeArea != null &&
            place.administrativeArea!.isNotEmpty &&
            !addressComponents.contains(place.administrativeArea)) {
          addressComponents.add(place.administrativeArea!);
        }

        if (place.postalCode != null && place.postalCode!.isNotEmpty) {
          addressComponents.add(place.postalCode!);
        }

        if (place.country != null &&
            place.country!.isNotEmpty &&
            !addressComponents.contains(place.country)) {
          addressComponents.add(place.country!);
        }

        final fullAddress = addressComponents.isNotEmpty
            ? addressComponents.join(', ')
            : '${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)}';

        state = state.copyWith(
          pickupAddress: fullAddress,
          isFetchingLocation: false,
        );
      } else {
        state = state.copyWith(
          pickupAddress:
              '${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)}',
          isFetchingLocation: false,
        );
      }
    } catch (_) {
      state = state.copyWith(
        pickupAddress:
            '${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)}',
        isFetchingLocation: false,
      );
    }
  }

  void setDropLocation(LatLng location, String address) {
    state = state.copyWith(dropLocation: location, dropAddress: address);
    calculateFare();
  }

  void clearDropLocation() {
    state = state.copyWith(
      clearDropLocation: true,
      fareEstimates: [],
      clearSelectedVehicleTypeId: true,
    );
    fetchNearbyDrivers();
  }

  void selectRideType(RideType type) {
    double fare = state.estimatedFare;
    final match = state.fareEstimates
        .where((e) => e.rideType == type)
        .firstOrNull;
    if (match != null) {
      fare = match.fare;
      state = state.copyWith(
        selectedRideType: type,
        selectedVehicleTypeId: match.vehicleTypeId,
        estimatedFare: fare,
      );
      fetchNearbyDrivers(vehicleTypeId: match.vehicleTypeId);
    } else {
      state = state.copyWith(
        selectedRideType: type,
        clearSelectedVehicleTypeId: true,
        estimatedFare: fare,
      );
      fetchNearbyDrivers();
    }
  }

  void selectVehicle(String vehicleTypeId, RideType type, double fare) {
    state = state.copyWith(
      selectedVehicleTypeId: vehicleTypeId,
      selectedRideType: type,
      estimatedFare: fare,
    );
    fetchNearbyDrivers(vehicleTypeId: vehicleTypeId);
  }

  void setPromoCode(String? code, {double discount = 0.0}) {
    if (code == null || code.trim().isEmpty) {
      state = state.copyWith(clearPromo: true, appliedDiscount: 0.0);
    } else {
      state = state.copyWith(promoCode: code, appliedDiscount: discount);
    }
  }

  void setPaymentMethod(String method) {
    state = state.copyWith(selectedPaymentMethod: method);
  }

  void setBookingForSomeoneElse({
    required bool isForSomeoneElse,
    String? name,
    String? phone,
    String? relation,
  }) {
    if (!isForSomeoneElse) {
      state = state.copyWith(
        isBookingForSomeoneElse: false,
        clearPassenger: true,
      );
    } else {
      state = state.copyWith(
        isBookingForSomeoneElse: true,
        passengerName: name,
        passengerPhone: phone,
        passengerRelation: relation ?? 'Friend',
      );
    }
  }

  Future<void> fetchSavedPassengers() async {
    final response = await _rideRepository.getSavedPassengers();
    if (response.isSuccess && response.data != null) {
      state = state.copyWith(savedPassengers: response.data);
    }
  }

  Future<bool> addSavedPassenger(SavedPassengerModel passenger) async {
    final response = await _rideRepository.addSavedPassenger(passenger);
    if (response.isSuccess && response.data != null) {
      // Same phone number again: the server updates that passenger, so replace it here too
      final saved = response.data!;
      final updatedList = [
        saved,
        ...state.savedPassengers.where((p) => p.id != saved.id),
      ];
      state = state.copyWith(savedPassengers: updatedList);
      return true;
    }
    return false;
  }

  Future<bool> deleteSavedPassenger(String id) async {
    final response = await _rideRepository.deleteSavedPassenger(id);
    if (response.isSuccess) {
      final updatedList = state.savedPassengers
          .where((p) => p.id != id)
          .toList();
      state = state.copyWith(savedPassengers: updatedList);
      return true;
    }
    return false;
  }

  /// Search locations for autocomplete
  Future<void> searchLocations(String query) async {
    if (query.trim().isEmpty) {
      state = state.copyWith(locationSuggestions: []);
      return;
    }

    state = state.copyWith(isSearchingLocation: true);

    final request = SearchLocationRequest(
      query: query,
      latitude: state.pickupLocation?.latitude,
      longitude: state.pickupLocation?.longitude,
    );

    final response = await _rideRepository.searchLocations(request);

    if (response.isSuccess && response.data != null) {
      state = state.copyWith(
        isSearchingLocation: false,
        locationSuggestions: response.data!,
      );
    } else {
      state = state.copyWith(
        isSearchingLocation: false,
        errorMessage: response.message,
      );
    }
  }

  /// Calculate dynamic fare, route polyline, and nearby drivers for selected pickup and drop points
  Future<void> calculateFare() async {
    if (state.pickupLocation == null || state.dropLocation == null) return;

    state = state.copyWith(isCalculatingFare: true);

    final request = CalculateFareRequest(
      pickupLat: state.pickupLocation!.latitude,
      pickupLng: state.pickupLocation!.longitude,
      dropLat: state.dropLocation!.latitude,
      dropLng: state.dropLocation!.longitude,
    );

    final routeRequest = RouteRequest(
      origin: RoutePoint(
        lat: state.pickupLocation!.latitude,
        lng: state.pickupLocation!.longitude,
      ),
      destination: RoutePoint(
        lat: state.dropLocation!.latitude,
        lng: state.dropLocation!.longitude,
      ),
    );

    final requestedVehicleTypeId = state.selectedVehicleTypeId;
    final nearbyDriversRequest = NearbyDriversRequest(
      lat: state.pickupLocation!.latitude,
      lng: state.pickupLocation!.longitude,
      vehicleTypeId: requestedVehicleTypeId,
    );

    final results = await Future.wait([
      _rideRepository.calculateFare(request),
      _rideRepository.getRoute(routeRequest),
      _rideRepository.getNearbyDrivers(nearbyDriversRequest),
    ]);

    final fareResponse = results[0] as ApiResponse<List<FareEstimateModel>>;
    final routeResponse = results[1] as ApiResponse<RouteResponse>;
    final driversResponse = results[2] as ApiResponse<List<NearbyDriverModel>>;

    List<LatLng> decodedPoints = [];
    if (routeResponse.isSuccess && routeResponse.data != null) {
      final polylineStr = routeResponse.data!.polyline;
      if (polylineStr.isNotEmpty) {
        try {
          final polylinePointsPlugin = PolylinePoints();
          final result = polylinePointsPlugin.decodePolyline(polylineStr);
          decodedPoints = result
              .map((p) => LatLng(p.latitude, p.longitude))
              .toList();
        } catch (_) {}
      }
    }

    List<NearbyDriverModel> nearbyDrivers = state.nearbyDrivers;
    if (driversResponse.isSuccess && driversResponse.data != null) {
      nearbyDrivers = driversResponse.data!;
    }

    if (fareResponse.isSuccess && fareResponse.data != null) {
      final estimates = fareResponse.data!;
      final firstEstimate = estimates.isNotEmpty ? estimates.first : null;
      final matchById = state.selectedVehicleTypeId != null
          ? estimates
              .where((e) => e.vehicleTypeId == state.selectedVehicleTypeId)
              .firstOrNull
          : null;
      final matchByType = estimates
          .where((e) => e.rideType == state.selectedRideType)
          .firstOrNull;
      final match = matchById ?? matchByType ?? firstEstimate;
      final selectedFare = match?.fare ?? 45.0;
      final selectedType = match?.rideType ?? state.selectedRideType;
      final selectedVehicleId = match?.vehicleTypeId;

      state = state.copyWith(
        isCalculatingFare: false,
        fareEstimates: estimates,
        estimatedFare: selectedFare,
        selectedRideType: selectedType,
        selectedVehicleTypeId: selectedVehicleId,
        polylinePoints: decodedPoints,
        nearbyDrivers: nearbyDrivers,
      );

      if (selectedVehicleId != null &&
          selectedVehicleId.isNotEmpty &&
          selectedVehicleId != requestedVehicleTypeId) {
        unawaited(fetchNearbyDrivers(vehicleTypeId: selectedVehicleId));
      }
    } else {
      state = state.copyWith(
        isCalculatingFare: false,
        polylinePoints: decodedPoints,
        nearbyDrivers: nearbyDrivers,
      );
    }
  }

  /// Send ride booking request to API
  Future<bool> bookRide({String? favoriteDriverId}) async {
    if (state.pickupLocation == null || state.dropLocation == null) {
      state = state.copyWith(
        errorMessage: 'Please select both pickup and drop location.',
      );
      return false;
    }

    state = state.copyWith(isBooking: true, errorMessage: null);

    try {
      final match =
          state.fareEstimates
              .where((e) => e.vehicleTypeId == state.selectedVehicleTypeId)
              .firstOrNull ??
          state.fareEstimates.firstOrNull;
      final vehicleTypeId =
          match?.vehicleTypeId ?? 'c3fbfe46-b6b8-43d7-bb25-ab77582b1897';

      final netFare = (state.estimatedFare - state.appliedDiscount).clamp(
        0.0,
        999999.0,
      );

      final request = BookRideRequest(
        vehicleTypeId: vehicleTypeId,
        pickupAddress: state.pickupAddress ?? 'Pickup Location',
        pickupLat: state.pickupLocation!.latitude,
        pickupLng: state.pickupLocation!.longitude,
        dropAddress: state.dropAddress ?? 'Drop Location',
        dropLat: state.dropLocation!.latitude,
        dropLng: state.dropLocation!.longitude,
        paymentMethod: state.selectedPaymentMethod,
        promoCode: state.promoCode,
        favoriteDriverId: favoriteDriverId,
        fare: netFare,
        finalFare: netFare,
        originalFare: state.estimatedFare,
        isForSomeoneElse: state.isBookingForSomeoneElse,
        passengerName: state.passengerName,
        passengerPhone: state.passengerPhone,
        passengerRelation: state.passengerRelation,
        sendSmsToPassenger: true,
      );

      final response = await _rideRepository.bookRide(request);

      if (response.isSuccess && response.data != null) {
        final ride = response.data!;
        final previousPoints = state.polylinePoints;
        final points = (ride.routePoints.length > 2)
            ? ride.routePoints
            : (previousPoints.length > 2 ? previousPoints : <LatLng>[]);

        state = state.copyWith(
          isBooking: false,
          currentRide: ride,
          polylinePoints: points,
        );
        _socketService.joinRide(ride.rideId);
        startActiveRidePolling();
        if (points.length <= 2) {
          fetchRouteForActiveRide(ride);
        }
        return true;
      } else {
        if (response.errors is Map && response.errors['code'] == 'PREVIOUS_RIDE_UNPAID') {
          await _ref.read(pendingRidePaymentProvider.notifier).refresh();
        }
        state = state.copyWith(
          isBooking: false,
          errorMessage:
              response.message ?? 'Failed to book ride. Please try again.',
        );
        return false;
      }
    } catch (e) {
      state = state.copyWith(
        isBooking: false,
        errorMessage: 'An error occurred while booking ride: ${e.toString()}',
      );
      return false;
    } finally {
      if (state.isBooking) {
        state = state.copyWith(isBooking: false);
      }
    }
  }

  Timer? _pollingTimer;

  void startActiveRidePolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      print('🚀 [Polling] Checking active ride status...');
      final response = await _rideRepository.getActiveRide();

      if (response.isSuccess) {
        if (response.data != null) {
          final ride = response.data!;

          // Guard: ignore if polled ride ID does not match current active ride
          if (state.currentRide != null &&
              ride.rideId.isNotEmpty &&
              state.currentRide!.rideId.isNotEmpty &&
              ride.rideId != state.currentRide!.rideId) {
            print(
              '⚠️ [Polling] Stale ride ID (${ride.rideId}) != active ride (${state.currentRide!.rideId}). Ignoring.',
            );
            return;
          }

          if (ride.status == RideStatus.completed) {
            _socketService.leaveRide(ride.rideId);
            stopActiveRidePolling();
            _invalidateRideHistory();
            if (_handledCompletedRideIds.contains(ride.rideId)) {
              print(
                '⚠️ [Polling] Completion for ${ride.rideId} already handled. Ignoring repeat trigger.',
              );
              state = state.copyWith(clearCurrentRide: true);
              return;
            }
            _handledCompletedRideIds.add(ride.rideId);
            print(
              '🎉 [Polling] Ride completed. Setting completedRide & clearing state.',
            );
            state = state.copyWith(
              clearCurrentRide: true,
              completedRide: ride,
              clearDropLocation: true,
              clearPromo: true,
              clearLiveDriverLocation: true,
              fareEstimates: [],
              nearbyDrivers: [],
              polylinePoints: [],
            );
          } else if (ride.status == RideStatus.cancelled) {
            print(
              '❌ [Polling] Ride cancelled (${ride.status}). Clearing state.',
            );
            _socketService.leaveRide(ride.rideId);
            stopActiveRidePolling();
            _invalidateRideHistory();
            state = state.copyWith(
              clearCurrentRide: true,
              clearDropLocation: true,
              clearPromo: true,
              clearLiveDriverLocation: true,
              fareEstimates: [],
              nearbyDrivers: [],
              polylinePoints: [],
            );
          } else {
            // Sync canonical locked polyline from backend ONLY when phase changes, we have no locked route,
            // or backend updated the locked route after a genuine driver reroute.
            // Never overwrite smoothly trimmed polyline with the same untrimmed route on every 3s poll!
            final hasSameLockedPhase = _lockedRouteRideId == ride.rideId &&
                _lockedRouteStatus == ride.status &&
                _lockedRoutePoints.length > 2;
            if (ride.routePoints.length > 2) {
              final incomingSig = _routeSignature(ride.routePoints);
              if (!hasSameLockedPhase || incomingSig != _lockedRouteSignature) {
                _lockedRouteRideId = ride.rideId;
                _lockedRouteStatus = ride.status;
                _lockedRoutePoints = List<LatLng>.unmodifiable(ride.routePoints);
                _lockedRouteSignature = incomingSig;
                _lockedRouteSnapIndex = 0;
                _consecutiveOffRouteCount = 0;
              }
            }
            List<LatLng> points = state.polylinePoints;
            if (points.length <= 2 && _lockedRoutePoints.length > 2) {
              points = _lockedRoutePoints;
            }

            // Intelligently merge captain details so polling never overwrites a valid name or plate
            CaptainModel? mergedCaptain = ride.captain;
            if (state.currentRide?.captain != null) {
              final oldCap = state.currentRide!.captain!;
              if (mergedCaptain != null) {
                final isOldNameValid = oldCap.name.isNotEmpty &&
                    oldCap.name.toLowerCase() != 'captain' &&
                    oldCap.name.toLowerCase() != 'driver' &&
                    oldCap.name.toLowerCase() != 'user';
                final isNewNameValid = mergedCaptain.name.isNotEmpty &&
                    mergedCaptain.name.toLowerCase() != 'captain' &&
                    mergedCaptain.name.toLowerCase() != 'driver' &&
                    mergedCaptain.name.toLowerCase() != 'user';

                final isOldPlateValid = oldCap.vehicleNumber.isNotEmpty &&
                    oldCap.vehicleNumber.toUpperCase() != 'UNKNOWN';
                final isNewPlateValid = mergedCaptain.vehicleNumber.isNotEmpty &&
                    mergedCaptain.vehicleNumber.toUpperCase() != 'UNKNOWN';

                mergedCaptain = CaptainModel(
                  id: mergedCaptain.id.isNotEmpty
                      ? mergedCaptain.id
                      : oldCap.id,
                  name: isNewNameValid
                      ? mergedCaptain.name
                      : (isOldNameValid ? oldCap.name : mergedCaptain.name),
                  phone: mergedCaptain.phone.isNotEmpty
                      ? mergedCaptain.phone
                      : oldCap.phone,
                  rating: mergedCaptain.rating > 0
                      ? mergedCaptain.rating
                      : oldCap.rating,
                  vehicleNumber: isNewPlateValid
                      ? mergedCaptain.vehicleNumber
                      : (isOldPlateValid
                          ? oldCap.vehicleNumber
                          : mergedCaptain.vehicleNumber),
                  vehicleModel: mergedCaptain.vehicleModel.isNotEmpty
                      ? mergedCaptain.vehicleModel
                      : oldCap.vehicleModel,
                  currentLat: mergedCaptain.currentLat ?? oldCap.currentLat,
                  currentLng: mergedCaptain.currentLng ?? oldCap.currentLng,
                );
              } else {
                mergedCaptain = oldCap;
              }
            }

            final resolvedFare = ride.fare > 0
                ? ride.fare
                : ((state.currentRide?.fare ?? 0) > 0
                    ? state.currentRide!.fare
                    : state.payableEstimate);

            final finalRide = RideModel(
              rideId: ride.rideId,
              status: ride.status,
              pickupAddress: ride.pickupAddress,
              pickupLat: ride.pickupLat,
              pickupLng: ride.pickupLng,
              dropAddress: ride.dropAddress,
              dropLat: ride.dropLat,
              dropLng: ride.dropLng,
              rideType: ride.rideType,
              fare: resolvedFare,
              otp: ride.otp ?? state.currentRide?.otp,
              captain: mergedCaptain,
              routePoints: ride.routePoints,
              createdAt: ride.createdAt,
              isForSomeoneElse: ride.isForSomeoneElse,
              passengerName: ride.passengerName,
              passengerPhone: ride.passengerPhone,
              passengerRelation: ride.passengerRelation,
              publicTrackingUrl: ride.publicTrackingUrl,
              shareMessage: ride.shareMessage,
            );

            // Sync polled captain coordinates into liveDriverLocation as a real-time fallback
            // if socket missed a packet or reconnected.
            DriverLocationUpdate? syncedLiveLoc = state.liveDriverLocation;
            final polledLat = mergedCaptain?.currentLat;
            final polledLng = mergedCaptain?.currentLng;
            if (polledLat != null &&
                polledLng != null &&
                polledLat != 0.0 &&
                polledLng != 0.0) {
              final existingLoc = state.liveDriverLocation;
              final coordsChanged = existingLoc == null ||
                  (existingLoc.lat - polledLat).abs() > 0.00001 ||
                  (existingLoc.lng - polledLng).abs() > 0.00001;
              if (coordsChanged) {
                syncedLiveLoc = DriverLocationUpdate(
                  rideId: finalRide.rideId,
                  driverId: mergedCaptain!.id,
                  driverName: mergedCaptain.name,
                  lat: polledLat,
                  lng: polledLng,
                  heading: existingLoc?.heading ?? 0.0,
                  speed: existingLoc?.speed ?? 0.0,
                  vehicleType: mergedCaptain.vehicleModel.isNotEmpty
                      ? mergedCaptain.vehicleModel
                      : finalRide.rideType.name,
                  plateNumber: mergedCaptain.vehicleNumber,
                );
              }
            }

            state = state.copyWith(
              currentRide: finalRide,
              liveDriverLocation: syncedLiveLoc,
              polylinePoints: points,
            );
            if (syncedLiveLoc != null &&
                syncedLiveLoc.lat != 0.0 &&
                syncedLiveLoc.lng != 0.0) {
              _maybeRefreshLiveRoute(
                finalRide,
                LatLng(syncedLiveLoc.lat, syncedLiveLoc.lng),
              );
            } else if (points.length <= 2) {
              fetchRouteForActiveRide(finalRide);
            }
            if ((mergedCaptain == null ||
                    mergedCaptain.name == 'Captain' ||
                    mergedCaptain.name.toLowerCase() == 'user' ||
                    mergedCaptain.name.toLowerCase() == 'driver') &&
                (ride.status == RideStatus.accepted ||
                    ride.status == RideStatus.arrived ||
                    ride.status == RideStatus.inProgress)) {
              fetchDriverProfile(ride.rideId);
            }
          }
        } else {
          // If backend returns no active ride (null) and we currently have a ride in state
          if (state.currentRide != null) {
            final active = state.currentRide!;
            _socketService.leaveRide(active.rideId);
            stopActiveRidePolling();
            _invalidateRideHistory();

            if (active.status == RideStatus.inProgress ||
                active.status == RideStatus.arrived) {
              print(
                '🎉 [Polling] In-progress ride concluded on backend. Setting completedRide.',
              );
              state = state.copyWith(
                clearCurrentRide: true,
                completedRide: active,
                clearDropLocation: true,
                clearPromo: true,
                clearLiveDriverLocation: true,
                fareEstimates: [],
                nearbyDrivers: [],
                polylinePoints: [],
              );
            } else {
              print(
                '🚀 [Polling] Active ride cancelled/removed on backend. Clearing state.',
              );
              state = state.copyWith(
                clearCurrentRide: true,
                clearDropLocation: true,
                clearPromo: true,
                clearLiveDriverLocation: true,
                fareEstimates: [],
                nearbyDrivers: [],
                polylinePoints: [],
              );
            }
          }
        }
      } else {
        print(
          '⚠️ [Polling] Active ride check transient error (${response.message}). Retrying in next cycle...',
        );
      }
    });
  }

  void stopActiveRidePolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  String? _lastCancelMessage;
  String? get lastCancelMessage => _lastCancelMessage;

  Future<bool> cancelActiveRide(
    String rideId, {
    String? reason,
    String? code,
  }) async {
    _lastCancelMessage = null;
    final finalReason = reason ?? 'Changed my mind';
    print('🚀 [API Request] Cancelling ride: $rideId (Reason: $finalReason, Code: $code)');

    // 1. Immediately stop polling timer to prevent race conditions & stale state overwrites
    stopActiveRidePolling();

    // 2. Emit socket cancel event & leave socket room
    _socketService.cancelRide(rideId, reason: finalReason);
    _socketService.leaveRide(rideId);
    _resetLockedRoute();

    // Invalidate cached ride history
    _invalidateRideHistory();

    // 3. Optimistically clear active ride state immediately so UI updates with 0ms delay
    state = state.copyWith(
      clearCurrentRide: true,
      clearDropLocation: true,
      clearPromo: true,
      clearLiveDriverLocation: true,
      fareEstimates: [],
      nearbyDrivers: [],
      polylinePoints: [],
    );

    // 4. Send cancellation request to backend
    try {
      final response = await _rideRepository.cancelRideWithReason(
        rideId,
        CancelRideRequest(reason: finalReason, code: code),
      );
      _lastCancelMessage = response.message;
      if (response.isSuccess) {
        // Refresh wallet balance & pending cancellation dues silently
        try {
          _ref.read(walletProvider.notifier).loadWallet(showLoader: false);
        } catch (_) {}
      }
      print(
        '🚀 [API Call Result] cancelActiveRide success: ${response.isSuccess}',
      );
      return response.isSuccess;
    } catch (e) {
      print('❌ [API Call Error] Error cancelling ride: $e');
      return false;
    }
  }

  /// Keeps ONE locked polyline synced with the Driver App:
  /// - While driver stays within 90m of the locked polyline: smoothly trims passed vertices locally (ZERO API calls, ZERO flicker!)
  /// - Only triggers a fallback reroute if driver deviates >90m off-route (for 2 consecutive updates or >175m) and backend hasn't pushed ride:route_updated yet
  void _maybeRefreshLiveRoute(RideModel ride, LatLng driverPos) {
    if (ride.status != RideStatus.accepted &&
        ride.status != RideStatus.inProgress) {
      return;
    }

    final hasLockedForPhase = _lockedRouteRideId == ride.rideId &&
        _lockedRouteStatus == ride.status &&
        _lockedRoutePoints.length > 2;

    if (!hasLockedForPhase) {
      if (ride.routePoints.length > 2 && ride.status == RideStatus.inProgress) {
        _lockRoutePoints(
          ride.rideId,
          ride.status,
          ride.routePoints,
          currentDriverPos: driverPos,
        );
        return;
      }
      if (!_isFetchingRoute) {
        fetchRouteForActiveRide(ride, driverPos: driverPos);
      }
      return;
    }

    final snap = PolylineRouteTracker.evaluate(
      _lockedRoutePoints,
      driverPos,
      minSegmentIndex: _lockedRouteSnapIndex,
    );
    if (snap == null) return;

    if (snap.offRouteMeters <= PolylineRouteTracker.offRouteThresholdMeters) {
      // Driver is ON the locked route: trim passed vertices smoothly with zero flicker & zero route jumps!
      _consecutiveOffRouteCount = 0;
      _lockedRouteSnapIndex = snap.segmentIndex;

      final double remKm = double.parse(snap.remainingDistanceKm.toStringAsFixed(2));
      final rawSpeedMs = state.liveDriverLocation?.speed ?? 0.0;
      final speedKmh = rawSpeedMs > 0 ? rawSpeedMs * 3.6 : 0.0;
      final effSpeedKmh = speedKmh >= 15.0 ? speedKmh.clamp(20.0, 45.0) : 26.0;
      final int remMins = remKm > 0 ? ((remKm / effSpeedKmh) * 60).round().clamp(1, 300) : 1;

      if (mounted) {
        state = state.copyWith(
          polylinePoints: snap.trimmedPoints,
          liveRouteDistanceKm: remKm,
          liveRouteDurationMinutes: remMins,
        );
      }
      return;
    }

    // Driver deviated off the locked route (>90m): fallback reroute only after confirmation + cooldown
    _consecutiveOffRouteCount++;
    final now = DateTime.now();
    final cooldownPassed = _lastRerouteAt == null ||
        now.difference(_lastRerouteAt!).inSeconds >= PolylineRouteTracker.rerouteCooldownSeconds;
    final shouldReroute = !_isFetchingRoute &&
        cooldownPassed &&
        (_consecutiveOffRouteCount >= PolylineRouteTracker.consecutiveOffRouteRequired ||
            snap.offRouteMeters >= PolylineRouteTracker.immediateRerouteMeters);

    if (shouldReroute) {
      _lastRerouteAt = now;
      _consecutiveOffRouteCount = 0;
      fetchRouteForActiveRide(ride, driverPos: driverPos);
    }
  }

  /// Fetches actual road driving route for an active ride (called ONCE per phase or on true off-route deviation)
  Future<void> fetchRouteForActiveRide(RideModel ride, {LatLng? driverPos}) async {
    if (_isFetchingRoute) return;
    _isFetchingRoute = true;
    try {
      double originLat = ride.pickupLat;
      double originLng = ride.pickupLng;
      double destLat = ride.dropLat;
      double destLng = ride.dropLng;

      if (driverPos != null &&
          driverPos.latitude != 0.0 &&
          driverPos.longitude != 0.0) {
        if (ride.status == RideStatus.accepted &&
            ride.pickupLat != 0.0 &&
            ride.pickupLng != 0.0) {
          originLat = driverPos.latitude;
          originLng = driverPos.longitude;
          destLat = ride.pickupLat;
          destLng = ride.pickupLng;
        } else if (ride.status == RideStatus.inProgress &&
            ride.dropLat != 0.0 &&
            ride.dropLng != 0.0) {
          originLat = driverPos.latitude;
          originLng = driverPos.longitude;
          destLat = ride.dropLat;
          destLng = ride.dropLng;
        }
      }

      if (originLat == 0.0 || destLat == 0.0) return;
      final routeRequest = RouteRequest(
        origin: RoutePoint(lat: originLat, lng: originLng),
        destination: RoutePoint(lat: destLat, lng: destLng),
      );
      final routeResponse = await _rideRepository.getRoute(routeRequest);
      if (routeResponse.isSuccess && routeResponse.data != null) {
        final routeData = routeResponse.data!;
        final polylineStr = routeData.polyline;
        if (polylineStr.isNotEmpty) {
          final polylinePointsPlugin = PolylinePoints();
          final result = polylinePointsPlugin.decodePolyline(polylineStr);
          if (result.length >= 2) {
            final decoded = result.map((p) => LatLng(p.latitude, p.longitude)).toList();
            _lockRoutePoints(
              ride.rideId,
              ride.status,
              decoded,
              distanceKm: routeData.distanceKm,
              durationMinutes: routeData.durationMinutes,
              currentDriverPos: driverPos,
            );
          }
        }
      }
    } catch (e) {
      print('⚠️ [RideProvider] Failed to fetch active ride route: $e');
    } finally {
      _isFetchingRoute = false;
    }
  }

  /// Fetches verified captain profile from API and locks real driver identity into active ride
  Future<void> fetchDriverProfile(String rideId) async {
    if (rideId.isEmpty) return;
    try {
      final response = await _rideRepository.getDriverProfile(rideId);
      if (response.isSuccess && response.data != null) {
        final profile = response.data!;
        if (state.currentRide != null &&
            state.currentRide!.rideId == rideId &&
            profile.name.isNotEmpty &&
            profile.name.toLowerCase() != 'user' &&
            profile.name.toLowerCase() != 'driver' &&
            profile.name.toLowerCase() != 'captain') {
          print(
            '👤 [RideNotifier] Fetched real driver profile: ${profile.name}, plate: ${profile.vehicleNumber}',
          );
          final currentCap = state.currentRide!.captain;
          final updatedCap = CaptainModel(
            id: profile.id.isNotEmpty ? profile.id : (currentCap?.id ?? ''),
            name: profile.name,
            phone: profile.phone.isNotEmpty
                ? profile.phone
                : (currentCap?.phone ?? ''),
            rating: profile.rating > 0
                ? profile.rating
                : (currentCap?.rating ?? 4.8),
            vehicleNumber: (profile.vehicleNumber.isNotEmpty &&
                    profile.vehicleNumber.toUpperCase() != 'UNKNOWN')
                ? profile.vehicleNumber
                : (currentCap?.vehicleNumber ?? ''),
            vehicleModel: profile.vehicleModel.isNotEmpty
                ? profile.vehicleModel
                : (currentCap?.vehicleModel ?? 'Standard Ride'),
            currentLat: currentCap?.currentLat,
            currentLng: currentCap?.currentLng,
          );

          if (mounted) {
            state = state.copyWith(
              currentRide: RideModel(
                rideId: state.currentRide!.rideId,
                status: state.currentRide!.status,
                pickupAddress: state.currentRide!.pickupAddress,
                pickupLat: state.currentRide!.pickupLat,
                pickupLng: state.currentRide!.pickupLng,
                dropAddress: state.currentRide!.dropAddress,
                dropLat: state.currentRide!.dropLat,
                dropLng: state.currentRide!.dropLng,
                rideType: state.currentRide!.rideType,
                fare: state.currentRide!.fare,
                otp: state.currentRide!.otp,
                captain: updatedCap,
                routePoints: state.currentRide!.routePoints,
                createdAt: state.currentRide!.createdAt,
                isForSomeoneElse: state.currentRide!.isForSomeoneElse,
                passengerName: state.currentRide!.passengerName,
                passengerPhone: state.currentRide!.passengerPhone,
                passengerRelation: state.currentRide!.passengerRelation,
                publicTrackingUrl: state.currentRide!.publicTrackingUrl,
                shareMessage: state.currentRide!.shareMessage,
              ),
            );
          }
        }
      }
    } catch (e) {
      print('⚠️ [RideNotifier] Failed to fetch driver profile: $e');
    }
  }

  @override
  void dispose() {
    _locationSubscription?.cancel();
    _statusSubscription?.cancel();
    _routeSubscription?.cancel();
    stopActiveRidePolling();
    super.dispose();
  }

  void clearCompletedRide() {
    _resetLockedRoute();
    state = state.copyWith(clearCompletedRide: true);
  }

  void resetRide() {
    _resetLockedRoute();
    state = const RideState();
  }

  void setCurrentRideForTesting(RideModel ride) {
    state = state.copyWith(currentRide: ride);
  }
}

final rideProvider = StateNotifierProvider<RideNotifier, RideState>((ref) {
  final repository = ref.watch(rideRepositoryProvider);
  final socketService = ref.watch(socketServiceProvider);
  return RideNotifier(repository, socketService, ref);
});

final recentPlacesProvider = FutureProvider<List<RecentPlaceModel>>((
  ref,
) async {
  final repo = ref.watch(rideRepositoryProvider);
  final response = await repo.getRecentPlaces();
  if (response.isSuccess && response.data != null) {
    return response.data!;
  }
  return [];
});

final cancelReasonsProvider = FutureProvider<List<CancelReasonModel>>((ref) async {
  final repository = ref.watch(rideRepositoryProvider);
  final response = await repository.getCancelReasons();
  if (response.isSuccess && response.data != null && response.data!.isNotEmpty) {
    return response.data!;
  }
  // Fallback defaults in case of network glitch or offline
  return const [
    CancelReasonModel(code: 'driver_delayed', label: 'Captain is taking too long to arrive'),
    CancelReasonModel(code: 'driver_asked_cancel', label: 'Captain requested to cancel'),
    CancelReasonModel(code: 'wrong_address', label: 'Entered wrong pickup or drop location'),
    CancelReasonModel(code: 'change_of_plans', label: 'Change of plans / No longer needed'),
    CancelReasonModel(code: 'booked_by_mistake', label: 'Booked by mistake'),
    CancelReasonModel(code: 'driver_denied_duty', label: 'Captain refused to go to destination'),
    CancelReasonModel(code: 'fare_issue', label: 'Expected lower fare or payment issue'),
    CancelReasonModel(code: 'other', label: 'Other reason'),
  ];
});

final cancelPreviewProvider =
    FutureProvider.autoDispose.family<CancelPreviewModel?, String>((ref, rideId) async {
  if (rideId.trim().isEmpty) return null;
  final repository = ref.watch(rideRepositoryProvider);
  final response = await repository.getCancelPreview(rideId);
  if (response.isSuccess && response.data != null) {
    return CancelPreviewModel.fromJson(response.data!);
  }
  return null;
});

final centerMapProvider = StateProvider<LatLng?>((ref) => null);
