import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../home/data/models/ride_models.dart';
import '../../home/presentation/widgets/map_shimmer_loading.dart';
import '../../home/providers/ride_provider.dart';

class MapViewWidget extends ConsumerStatefulWidget {
  const MapViewWidget({super.key});

  @override
  ConsumerState<MapViewWidget> createState() => _MapViewWidgetState();
}

class _MapViewWidgetState extends ConsumerState<MapViewWidget> with SingleTickerProviderStateMixin {
  GoogleMapController? _mapController;
  final Map<String, BitmapDescriptor> _customIcons = {};
  LatLng? _currentCameraTarget;
  bool _hasInitialLocation = false;

  // Driver Marker Smooth Animation Variables
  AnimationController? _animController;
  LatLng? _animOldPos;
  LatLng? _animTargetPos;
  double _animOldHeading = 0.0;
  double _animTargetHeading = 0.0;
  LatLng? _animatedDriverPos;
  double _animatedDriverHeading = 0.0;
  DateTime? _lastCameraFollowAt;
  bool _hasFittedActiveRideBounds = false;

  static const LatLng _defaultLocation = LatLng(28.6139, 77.2090); // New Delhi

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
    _animController!.addListener(_onAnimationTick);
    _loadCustomMarkerIcons();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final s = ref.read(rideProvider);
      if (s.liveDriverLocation != null) {
        _updateDriverPositionAndAnimate(
          LatLng(s.liveDriverLocation!.lat, s.liveDriverLocation!.lng),
          s.liveDriverLocation!.heading,
        );
      } else if (s.currentRide?.captain?.currentLat != null &&
          s.currentRide?.captain?.currentLng != null) {
        _updateDriverPositionAndAnimate(
          LatLng(s.currentRide!.captain!.currentLat!, s.currentRide!.captain!.currentLng!),
          0.0,
        );
      }
    });
  }

  void _onAnimationTick() {
    if (_animOldPos != null && _animTargetPos != null && mounted) {
      final t = _animController!.value;
      final lat = lerpDouble(_animOldPos!.latitude, _animTargetPos!.latitude, t) ?? _animTargetPos!.latitude;
      final lng = lerpDouble(_animOldPos!.longitude, _animTargetPos!.longitude, t) ?? _animTargetPos!.longitude;
      final heading = _lerpAngle(_animOldHeading, _animTargetHeading, t);

      setState(() {
        _animatedDriverPos = LatLng(lat, lng);
        _animatedDriverHeading = heading;
      });
    }
  }

  double _lerpAngle(double start, double end, double t) {
    double difference = (end - start) % 360;
    if (difference > 180) {
      difference -= 360;
    } else if (difference < -180) {
      difference += 360;
    }
    return (start + difference * t) % 360;
  }

  void _updateDriverPositionAndAnimate(LatLng newPos, double newHeading) {
    if (newPos.latitude == 0.0 && newPos.longitude == 0.0) return;

    if (_animatedDriverPos == null) {
      _animatedDriverPos = newPos;
      _animatedDriverHeading = newHeading;
      _animOldPos = newPos;
      _animTargetPos = newPos;
      _animOldHeading = newHeading;
      _animTargetHeading = newHeading;
      if (mounted) setState(() {});
      return;
    }

    // Ignore duplicate target coordinates so animation never restarts mid-flight
    if (_animTargetPos != null && !_isDriverMoved(_animTargetPos!, newPos)) {
      if ((newHeading - _animTargetHeading).abs() > 5.0 && mounted) {
        setState(() {
          _animatedDriverHeading = newHeading;
          _animTargetHeading = newHeading;
        });
      }
      return;
    }

    // Smoothly interpolate from current rendered position to the new live coordinate
    _animOldPos = _animatedDriverPos;
    _animTargetPos = newPos;
    _animOldHeading = _animatedDriverHeading;
    _animTargetHeading = newHeading;
    _animController!.forward(from: 0.0);

    // Smoothly keep live driver in view (throttled to avoid jarring camera jumps)
    final now = DateTime.now();
    if (_mapController != null &&
        (_lastCameraFollowAt == null ||
            now.difference(_lastCameraFollowAt!).inSeconds >= 3)) {
      _lastCameraFollowAt = now;
      _mapController?.animateCamera(CameraUpdate.newLatLng(newPos));
    }
  }

  bool _isDriverMoved(LatLng p1, LatLng p2) {
    return (p1.latitude - p2.latitude).abs() > 0.00001 ||
        (p1.longitude - p2.longitude).abs() > 0.00001;
  }

  Future<BitmapDescriptor> _createPickupMarkerIcon({double fontSize = 14.0}) async {
    final pictureRecorder = PictureRecorder();
    final canvas = Canvas(pictureRecorder);

    final textPainter = TextPainter(
      text: TextSpan(
        text: 'Pickup Point',
        style: TextStyle(color: Colors.white, fontSize: fontSize, fontWeight: FontWeight.bold, letterSpacing: 0.2),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();

    const double horizontalPadding = 12.0;
    const double verticalPadding = 6.0;
    final double pillWidth = textPainter.width + (horizontalPadding * 2);
    final double pillHeight = textPainter.height + (verticalPadding * 2);
    const double dotSize = 10.0;
    const double gap = 4.0;
    final double totalWidth = pillWidth + 8.0;
    final double totalHeight = pillHeight + gap + dotSize + 4.0;

    // 1. Draw Shadow
    final shadowPaint = Paint()
      ..color = const Color(0x33000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0);
    final pillRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH((totalWidth - pillWidth) / 2, 2, pillWidth, pillHeight),
      Radius.circular(pillHeight / 2),
    );
    canvas.drawRRect(pillRRect.shift(const Offset(0, 2)), shadowPaint);

    // 2. Draw Green Pill
    final pillPaint = Paint()
      ..color =
          const Color(0xFF10B981) // Green success color
      ..style = PaintingStyle.fill;
    canvas.drawRRect(pillRRect, pillPaint);

    // 3. Draw Text "Pickup Point" inside the pill
    textPainter.paint(canvas, Offset((totalWidth - textPainter.width) / 2, 2 + verticalPadding));

    // 4. Draw Dot at bottom
    final dotCenter = Offset(totalWidth / 2, 2 + pillHeight + gap + (dotSize / 2));
    final dotPaint = Paint()
      ..color = const Color(0xFF10B981)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(dotCenter, dotSize / 2, dotPaint);

    final whiteBorderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(dotCenter, dotSize / 2 - 0.5, whiteBorderPaint);

    final image = await pictureRecorder.endRecording().toImage(totalWidth.toInt(), totalHeight.toInt());
    final ByteData? byteData = await image.toByteData(format: ImageByteFormat.png);
    if (byteData == null) return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen);
    return BitmapDescriptor.bytes(byteData.buffer.asUint8List());
  }

  Future<void> _loadCustomMarkerIcons() async {
    try {
      final bikeIcon = await BitmapDescriptor.asset(const ImageConfiguration(size: Size(42, 42)), 'assets/arial_images/bike_ariel.png');
      final autoIcon = await BitmapDescriptor.asset(const ImageConfiguration(size: Size(42, 42)), 'assets/arial_images/auto_ariel.png');
      final carIcon = await BitmapDescriptor.asset(const ImageConfiguration(size: Size(42, 42)), 'assets/arial_images/car_ariel.png');
      final pickupIcon = await _createPickupMarkerIcon();
      final pickupPinIcon = await BitmapDescriptor.asset(const ImageConfiguration(size: Size(48, 48)), 'assets/mapPins/p.png');
      final dropPinIcon = await BitmapDescriptor.asset(const ImageConfiguration(size: Size(48, 48)), 'assets/mapPins/d.png');

      if (mounted) {
        setState(() {
          _customIcons['bike'] = bikeIcon;
          _customIcons['auto'] = autoIcon;
          _customIcons['car'] = carIcon;
          _customIcons['pickup'] = pickupIcon;
          _customIcons['pickup_pin'] = pickupPinIcon;
          _customIcons['drop_pin'] = dropPinIcon;
        });
      }
    } catch (_) {}
  }

  void _animateToLocation(LatLng position, {bool instant = false}) {
    if (instant) {
      _mapController?.moveCamera(CameraUpdate.newLatLngZoom(position, 15.5));
    } else {
      _mapController?.animateCamera(CameraUpdate.newLatLngZoom(position, 15));
    }
  }

  bool _isFar(LatLng p1, LatLng p2) {
    return (p1.latitude - p2.latitude).abs() > 0.0001 || (p1.longitude - p2.longitude).abs() > 0.0001;
  }

  void _fitBounds(List<LatLng> points) {
    if (points.isEmpty || _mapController == null) return;
    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;
    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }
    LatLngBounds bounds = LatLngBounds(southwest: LatLng(minLat, minLng), northeast: LatLng(maxLat, maxLng));
    try {
      _mapController?.animateCamera(CameraUpdate.newLatLngBounds(bounds, 80));
    } catch (_) {}
  }

  @override
  void dispose() {
    _animController?.removeListener(_onAnimationTick);
    _animController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rideState = ref.watch(rideProvider);
    final activeRide = rideState.currentRide;
    final liveDriverUpdate = rideState.liveDriverLocation;

    final isLocationFetched = (rideState.pickupLocation != null &&
            !rideState.isFetchingLocation &&
            rideState.pickupAddress != null &&
            rideState.pickupAddress!.trim().isNotEmpty &&
            rideState.pickupAddress != 'Fetching location...' &&
            rideState.pickupAddress != 'Fetching current location...' &&
            rideState.pickupAddress != 'Locating...') ||
        activeRide != null;

    if (isLocationFetched && !_hasInitialLocation) {
      _hasInitialLocation = true;
    }

    final showMapShimmer = !_hasInitialLocation && activeRide == null;

    ref.listen(rideProvider, (previous, next) {
      if (next.currentRide == null) {
        if (_animatedDriverPos != null) {
          _animController?.stop();
          _animatedDriverPos = null;
          _animOldPos = null;
          _animTargetPos = null;
          _hasFittedActiveRideBounds = false;
        }
        if (next.pickupLocation != null &&
            next.pickupLocation != previous?.pickupLocation) {
          if (_currentCameraTarget == null ||
              _isFar(_currentCameraTarget!, next.pickupLocation!)) {
            _animateToLocation(
              next.pickupLocation!,
              instant: previous?.pickupLocation == null,
            );
          }
        }
        return;
      }

      // 1. Trigger smooth marker animation ONLY when live coordinates actually update (never inside build!)
      final nextLive = next.liveDriverLocation;
      final prevLive = previous?.liveDriverLocation;
      if (nextLive != null &&
          (prevLive == null ||
              nextLive.lat != prevLive.lat ||
              nextLive.lng != prevLive.lng ||
              nextLive.heading != prevLive.heading)) {
        _updateDriverPositionAndAnimate(
          LatLng(nextLive.lat, nextLive.lng),
          nextLive.heading,
        );
      } else if (nextLive == null &&
          next.currentRide?.captain?.currentLat != null &&
          next.currentRide?.captain?.currentLng != null &&
          (next.currentRide?.captain?.currentLat !=
                  previous?.currentRide?.captain?.currentLat ||
              next.currentRide?.captain?.currentLng !=
                  previous?.currentRide?.captain?.currentLng)) {
        _updateDriverPositionAndAnimate(
          LatLng(
            next.currentRide!.captain!.currentLat!,
            next.currentRide!.captain!.currentLng!,
          ),
          0.0,
        );
      }

      // 2. Fit camera bounds only when ride starts, status transitions, or polyline arrives first time
      final rideChanged =
          next.currentRide?.rideId != previous?.currentRide?.rideId;
      final statusChanged =
          next.currentRide?.status != previous?.currentRide?.status;
      final polylineJustLoaded =
          next.polylinePoints.isNotEmpty &&
          (previous?.polylinePoints.isEmpty ?? true);

      if (rideChanged || statusChanged || (polylineJustLoaded && !_hasFittedActiveRideBounds)) {
        if (next.polylinePoints.isNotEmpty) {
          _hasFittedActiveRideBounds = true;
          _fitBounds(next.polylinePoints);
        }
      }
    });

    final Set<Marker> markers = {};
    final Set<Polyline> polylines = {};

    if (activeRide != null) {
      // Active Ride Mode: Show assigned driver aerial icon and pickup/drop (and route)
      final captain = activeRide.captain;
      final driverPos =
          _animatedDriverPos ?? (captain != null && captain.currentLat != null ? LatLng(captain.currentLat!, captain.currentLng!) : null);

      if (driverPos != null) {
        BitmapDescriptor assignedIcon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange);
        final vTypeStr = (liveDriverUpdate?.vehicleType ?? activeRide.rideType.name).toLowerCase();
        if (vTypeStr.contains('bike') && _customIcons.containsKey('bike')) {
          assignedIcon = _customIcons['bike']!;
        } else if (vTypeStr.contains('auto') && _customIcons.containsKey('auto')) {
          assignedIcon = _customIcons['auto']!;
        } else if (_customIcons.containsKey('car')) {
          assignedIcon = _customIcons['car']!;
        }

        markers.add(
          Marker(
            markerId: const MarkerId('assigned_driver'),
            position: driverPos,
            rotation: _animatedDriverHeading,
            anchor: const Offset(0.5, 0.5),
            icon: assignedIcon,
            infoWindow: InfoWindow(title: captain?.name ?? 'Driver', snippet: captain?.vehicleNumber ?? 'On the way'),
          ),
        );
      }

      final isInProgress = activeRide.status == RideStatus.inProgress;
      if (isInProgress) {
        markers.add(
          Marker(
            markerId: const MarkerId('drop_location'),
            position: LatLng(activeRide.dropLat, activeRide.dropLng),
            icon: _customIcons['drop_pin'] ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
            anchor: const Offset(0.5, 1.0),
            infoWindow: const InfoWindow(title: 'Destination', snippet: 'Trip destination'),
          ),
        );
      } else {
        markers.add(
          Marker(
            markerId: const MarkerId('pickup_location'),
            position: LatLng(activeRide.pickupLat, activeRide.pickupLng),
            icon: _customIcons['pickup_pin'] ?? _customIcons['pickup'] ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
            anchor: const Offset(0.5, 1.0),
            infoWindow: const InfoWindow(title: 'Pickup Location', snippet: 'Your ride pickup'),
          ),
        );
      }

      if (rideState.polylinePoints.isNotEmpty) {
        polylines.add(
          Polyline(
            polylineId: const PolylineId('active_ride_route'),
            points: rideState.polylinePoints,
            color: const Color(0xFFFF9500), // Amber / Orange route
            width: 5,
            startCap: Cap.roundCap,
            endCap: Cap.roundCap,
            jointType: JointType.round,
          ),
        );
      }
    } else {
      // Initial Search / Booking Mode (Only show pickup marker if drop is also selected; otherwise center pin overlay is used)
      if (rideState.dropLocation != null) {
        if (rideState.pickupLocation != null) {
          markers.add(
            Marker(
              markerId: const MarkerId('pickup'),
              position: rideState.pickupLocation!,
              icon: _customIcons['pickup_pin'] ?? _customIcons['pickup'] ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
              anchor: const Offset(0.5, 1.0),
              infoWindow: InfoWindow(title: 'Pickup Point 📍', snippet: rideState.pickupAddress ?? 'Your Pickup Location'),
            ),
          );
        }

        markers.add(
          Marker(
            markerId: const MarkerId('drop'),
            position: rideState.dropLocation!,
            icon: _customIcons['drop_pin'] ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
            anchor: const Offset(0.5, 1.0),
            infoWindow: const InfoWindow(title: 'Drop Location'),
          ),
        );
      }

      // Add Nearby Drivers Markers filtered by selected vehicle type
      final visibleDrivers = rideState.nearbyDrivers.where(
        (driver) => driver.matchesSelection(
          selectedRideType: rideState.selectedRideType,
          selectedVehicleTypeId: rideState.selectedVehicleTypeId,
        ),
      );

      for (final driver in visibleDrivers) {
        final effectiveType = parseRideTypeOrNull(driver.vehicleType) ?? rideState.selectedRideType;
        BitmapDescriptor markerIcon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure);
        if (effectiveType == RideType.bike && _customIcons.containsKey('bike')) {
          markerIcon = _customIcons['bike']!;
        } else if (effectiveType == RideType.auto && _customIcons.containsKey('auto')) {
          markerIcon = _customIcons['auto']!;
        } else if (effectiveType == RideType.cab && _customIcons.containsKey('car')) {
          markerIcon = _customIcons['car']!;
        }

        final displayVehicle = driver.vehicleType.isNotEmpty
            ? driver.vehicleType
            : rideState.selectedRideType.name.toUpperCase();

        markers.add(
          Marker(
            markerId: MarkerId('driver_${driver.driverId}_${effectiveType.name}'),
            position: LatLng(driver.latitude, driver.longitude),
            rotation: driver.heading,
            anchor: const Offset(0.5, 0.5),
            icon: markerIcon,
            infoWindow: InfoWindow(title: '$displayVehicle • ⭐ ${driver.rating}'),
          ),
        );
      }

      if (rideState.polylinePoints.isNotEmpty) {
        polylines.add(
          Polyline(
            polylineId: const PolylineId('route'),
            points: rideState.polylinePoints,
            color: const Color(0xFFFF9500),
            width: 5,
            startCap: Cap.roundCap,
            endCap: Cap.roundCap,
            jointType: JointType.round,
          ),
        );
      }
    }

    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition: CameraPosition(
            target: activeRide != null ? LatLng(activeRide.pickupLat, activeRide.pickupLng) : (rideState.pickupLocation ?? _defaultLocation),
            zoom: 15.0,
          ),
          myLocationEnabled: true,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
          markers: markers,
          polylines: polylines,
          onCameraMove: (position) {
            _currentCameraTarget = position.target;
            if (_hasInitialLocation &&
                activeRide == null &&
                rideState.dropLocation == null &&
                (rideState.pickupLocation == null || _isFar(position.target, rideState.pickupLocation!))) {
              ref.read(rideProvider.notifier).setFetchingLocation(true);
            }
          },
          onCameraIdle: () {
            if (!_hasInitialLocation) return;
            if (activeRide == null && rideState.dropLocation == null && _currentCameraTarget != null) {
              if (rideState.pickupLocation == null || _isFar(_currentCameraTarget!, rideState.pickupLocation!)) {
                ref.read(rideProvider.notifier).updatePickupFromCoordinates(_currentCameraTarget!);
              } else if (rideState.isFetchingLocation) {
                ref.read(rideProvider.notifier).setFetchingLocation(false);
              }
            }
          },
          onMapCreated: (controller) {
            _mapController = controller;
            if (activeRide != null && rideState.polylinePoints.isNotEmpty) {
              _fitBounds(rideState.polylinePoints);
            } else if (rideState.pickupLocation != null) {
              _animateToLocation(rideState.pickupLocation!, instant: true);
            }
          },
        ),

        // Shimmer overlay displayed on app open until user's current location is properly fetched
        IgnorePointer(
          ignoring: !showMapShimmer,
          child: AnimatedOpacity(
            opacity: showMapShimmer ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOut,
            child: const MapShimmerLoading(),
          ),
        ),
      ],
    );
  }
}
