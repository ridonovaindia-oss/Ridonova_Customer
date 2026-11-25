import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/shimmer_widget.dart';
export 'map_shimmer_loading.dart';

/// Shimmer loading widget for the Home / Ride Tab bottom sheet
/// displayed while current location is being fetched.
class HomeScreenShimmerLoading extends StatelessWidget {
  final ScrollController? scrollController;

  const HomeScreenShimmerLoading({super.key, this.scrollController});

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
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

        // Pickup Location Row Shimmer
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Shimmer(
            child: Row(
              children: [
                const ShimmerCircle(size: 20),
                const Gap(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      ShimmerBox(width: 160, height: 14, borderRadius: 4),
                      Gap(6),
                      ShimmerBox(width: 100, height: 10, borderRadius: 4),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const Gap(16),

        // Main Search Bar Trigger Shimmer
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.2), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Shimmer(
            child: Row(
              children: [
                const ShimmerCircle(size: 24),
                const Gap(12),
                const Expanded(
                  child: ShimmerBox(width: 180, height: 16, borderRadius: 6),
                ),
                const ShimmerCircle(size: 28),
              ],
            ),
          ),
        ),
        const Gap(24),

        // Recent Destinations Header Shimmer
        Shimmer(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              ShimmerBox(width: 140, height: 16, borderRadius: 4),
              ShimmerBox(width: 60, height: 14, borderRadius: 4),
            ],
          ),
        ),
        const Gap(12),

        // Recent Places List Item Shimmers (3 items)
        for (int i = 0; i < 3; i++) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Shimmer(
              child: Row(
                children: [
                  const ShimmerCircle(size: 36),
                  const Gap(14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        ShimmerBox(width: 140, height: 14, borderRadius: 4),
                        Gap(6),
                        ShimmerBox(width: 200, height: 10, borderRadius: 4),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const Gap(16),

        // Promotional Banner Shimmer
        const Shimmer(
          child: ShimmerBox(width: double.infinity, height: 90, borderRadius: 14),
        ),
      ],
    );
  }
}

/// Shimmer badge for the center map pickup pin location text
class ShimmerPickupBadge extends StatelessWidget {
  const ShimmerPickupBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: const Shimmer(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ShimmerCircle(size: 10),
            Gap(8),
            ShimmerBox(width: 90, height: 12, borderRadius: 4),
          ],
        ),
      ),
    );
  }
}
