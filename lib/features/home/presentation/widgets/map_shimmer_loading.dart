import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/shimmer_widget.dart';

/// Full-screen map shimmer placeholder displayed when the app launches (or resumes from kill)
/// until the user's current GPS location and reverse-geocoded address are properly resolved.
class MapShimmerLoading extends StatelessWidget {
  final bool showRadar;
  final Alignment radarAlignment;

  const MapShimmerLoading({
    super.key,
    this.showRadar = true,
    this.radarAlignment = const Alignment(0.0, -0.22),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF1F5F9), // Slate-100 base map surface
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Shimmering road network, blocks & waterway
          Shimmer(
            baseColor: const Color(0xFFE2E8F0),
            highlightColor: const Color(0xFFFFFFFF),
            duration: const Duration(milliseconds: 1600),
            child: CustomPaint(
              size: Size.infinite,
              painter: _MapSkeletonPainter(
                roadColor: Colors.white,
                blockColor: const Color(0xFFEDF2F7),
                waterColor: const Color(0xFFE0F2FE),
                parkColor: const Color(0xFFE6F4EA),
              ),
            ),
          ),

          // 2. Concentric animated radar scan waves radiating from the pickup pin point
          if (showRadar)
            _MapRadarPulse(alignment: radarAlignment),
        ],
      ),
    );
  }
}

/// Custom painter for authentic map elements (arterial roads, highway, blocks, parks, waterway)
class _MapSkeletonPainter extends CustomPainter {
  final Color roadColor;
  final Color blockColor;
  final Color waterColor;
  final Color parkColor;

  _MapSkeletonPainter({
    required this.roadColor,
    required this.blockColor,
    required this.waterColor,
    required this.parkColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. City Blocks & Parks
    final blockPaint = Paint()
      ..color = blockColor
      ..style = PaintingStyle.fill;

    final parkPaint = Paint()
      ..color = parkColor
      ..style = PaintingStyle.fill;

    // Top-left sector blocks
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.05, h * 0.06, w * 0.38, h * 0.08), const Radius.circular(8)), blockPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.05, h * 0.16, w * 0.22, h * 0.07), const Radius.circular(8)), parkPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.30, h * 0.16, w * 0.13, h * 0.07), const Radius.circular(8)), blockPaint);

    // Top-right sector blocks
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.52, h * 0.05, w * 0.42, h * 0.09), const Radius.circular(8)), blockPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.52, h * 0.16, w * 0.42, h * 0.07), const Radius.circular(8)), blockPaint);

    // Mid-left sector blocks (around pickup pin area)
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.05, h * 0.26, w * 0.28, h * 0.11), const Radius.circular(8)), blockPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.05, h * 0.39, w * 0.38, h * 0.09), const Radius.circular(8)), parkPaint);

    // Mid-right sector blocks
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.58, h * 0.26, w * 0.36, h * 0.10), const Radius.circular(8)), blockPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.58, h * 0.38, w * 0.36, h * 0.09), const Radius.circular(8)), blockPaint);

    // Bottom sector blocks (behind bottom sheet)
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.05, h * 0.51, w * 0.40, h * 0.11), const Radius.circular(8)), blockPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.52, h * 0.51, w * 0.42, h * 0.11), const Radius.circular(8)), blockPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.05, h * 0.65, w * 0.42, h * 0.13), const Radius.circular(8)), blockPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.54, h * 0.65, w * 0.40, h * 0.13), const Radius.circular(8)), parkPaint);

    // 2. Curved River / Waterway across diagonal
    final waterPaint = Paint()
      ..color = waterColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.07
      ..strokeCap = StrokeCap.round;

    final waterPath = Path();
    waterPath.moveTo(-w * 0.1, h * 0.33);
    waterPath.cubicTo(w * 0.2, h * 0.30, w * 0.3, h * 0.22, w * 0.46, h * 0.24);
    waterPath.cubicTo(w * 0.7, h * 0.26, w * 0.85, h * 0.18, w * 1.1, h * 0.20);
    canvas.drawPath(waterPath, waterPaint);

    // 3. Road Network (Highway, Arterials, Streets & Roundabout)
    final highwayPaint = Paint()
      ..color = roadColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 20.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final arterialPaint = Paint()
      ..color = roadColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final streetPaint = Paint()
      ..color = roadColor.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round;

    // Diagonal Express Highway
    final highwayPath = Path();
    highwayPath.moveTo(-20, h * 0.82);
    highwayPath.cubicTo(w * 0.25, h * 0.62, w * 0.45, h * 0.42, w * 0.48, h * 0.35);
    highwayPath.cubicTo(w * 0.52, h * 0.28, w * 0.75, h * 0.13, w + 20, h * 0.07);
    canvas.drawPath(highwayPath, highwayPaint);

    // North-South Central Arterial
    final arterialPath = Path();
    arterialPath.moveTo(w * 0.47, -20);
    arterialPath.lineTo(w * 0.47, h + 20);
    canvas.drawPath(arterialPath, arterialPaint);

    // East-West Cross Streets
    canvas.drawLine(Offset(-20, h * 0.15), Offset(w + 20, h * 0.15), arterialPaint);
    canvas.drawLine(Offset(-20, h * 0.25), Offset(w + 20, h * 0.25), arterialPaint);
    canvas.drawLine(Offset(-20, h * 0.49), Offset(w + 20, h * 0.49), arterialPaint);
    canvas.drawLine(Offset(-20, h * 0.63), Offset(w + 20, h * 0.63), arterialPaint);

    // Minor Connector Streets
    canvas.drawLine(Offset(w * 0.28, h * 0.05), Offset(w * 0.28, h * 0.25), streetPaint);
    canvas.drawLine(Offset(w * 0.75, h * 0.15), Offset(w * 0.75, h * 0.49), streetPaint);
    canvas.drawLine(Offset(w * 0.20, h * 0.49), Offset(w * 0.20, h * 0.82), streetPaint);
    canvas.drawLine(Offset(w * 0.80, h * 0.49), Offset(w * 0.80, h * 0.82), streetPaint);

    // Roundabout Intersection
    final roundaboutCenter = Offset(w * 0.47, h * 0.49);
    final roundaboutPaint = Paint()
      ..color = roadColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12.0;
    canvas.drawCircle(roundaboutCenter, 20.0, roundaboutPaint);
  }

  @override
  bool shouldRepaint(covariant _MapSkeletonPainter oldDelegate) => false;
}

/// Animated radar pulse rings radiating outwards from the pickup location pin
class _MapRadarPulse extends StatefulWidget {
  final Alignment alignment;

  const _MapRadarPulse({required this.alignment});

  @override
  State<_MapRadarPulse> createState() => _MapRadarPulseState();
}

class _MapRadarPulseState extends State<_MapRadarPulse> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: widget.alignment,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return CustomPaint(
            size: const Size(200, 200),
            painter: _RadarPulsePainter(progress: _controller.value),
          );
        },
      ),
    );
  }
}

class _RadarPulsePainter extends CustomPainter {
  final double progress;

  _RadarPulsePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const maxRadius = 90.0;
    const baseColor = AppColors.primary; // Green brand color

    for (int i = 0; i < 3; i++) {
      final ringProgress = (progress + (i * 0.33)) % 1.0;
      final radius = 10.0 + (maxRadius - 10.0) * ringProgress;
      final opacity = (1.0 - ringProgress).clamp(0.0, 1.0) * 0.35;

      final strokePaint = Paint()
        ..color = baseColor.withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(center, radius, strokePaint);

      // Subtle filled aura for the innermost expanding wave
      if (ringProgress < 0.5) {
        final fillOpacity = (1.0 - (ringProgress / 0.5)).clamp(0.0, 1.0) * 0.08;
        final fillPaint = Paint()
          ..color = baseColor.withValues(alpha: fillOpacity)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, radius, fillPaint);
      }
    }

    // Core radar anchor dot
    final corePaint = Paint()
      ..color = baseColor.withValues(alpha: 0.75)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 4.0, corePaint);
  }

  @override
  bool shouldRepaint(covariant _RadarPulsePainter oldDelegate) => oldDelegate.progress != progress;
}

