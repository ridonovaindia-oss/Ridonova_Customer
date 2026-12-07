import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/app_image_utils.dart';
import '../../../core/utils/app_snackbar.dart';
import '../data/models/favorite_driver_model.dart';
import '../data/repositories/ride_repository.dart';
import '../providers/favorite_drivers_provider.dart';

class FavoriteDriversScreen extends ConsumerStatefulWidget {
  const FavoriteDriversScreen({super.key});

  @override
  ConsumerState<FavoriteDriversScreen> createState() => _FavoriteDriversScreenState();
}

class _FavoriteDriversScreenState extends ConsumerState<FavoriteDriversScreen> {
  String _selectedFilter = 'all'; // 'all', 'available', 'offline'

  @override
  Widget build(BuildContext context) {
    final favoritesAsync = ref.watch(favoriteDriversProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Favorite Captains',
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.primary),
            onPressed: () {
              ref.invalidate(favoriteDriversProvider);
            },
          ),
        ],
      ),
      body: favoritesAsync.when(
        data: (response) => _buildContent(context, response),
        loading: () => const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: AppColors.primary),
              Gap(16),
              Text('Fetching favorite drivers...', style: TextStyle(color: AppColors.textSecondary)),
            ],
          ),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: AppColors.error, size: 60),
                const Gap(16),
                const Text('Failed to load favorite drivers', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Gap(8),
                Text(err.toString(), style: const TextStyle(fontSize: 13, color: AppColors.textSecondary), textAlign: TextAlign.center),
                const Gap(20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                  onPressed: () => ref.invalidate(favoriteDriversProvider),
                  child: const Text('Retry', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, FavoriteDriversListResponse response) {
    final allFavs = response.favorites;
    final availableFavs = allFavs.where((f) => f.isAvailable).toList();
    final offlineFavs = allFavs.where((f) => !f.isAvailable).toList();

    List<FavoriteDriverModel> filteredList = allFavs;
    if (_selectedFilter == 'available') {
      filteredList = availableFavs;
    } else if (_selectedFilter == 'offline') {
      filteredList = offlineFavs;
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(favoriteDriversProvider);
      },
      child: ListView(
        padding: const EdgeInsets.all(20),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          // Header Info Banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F2B5C), AppColors.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 24,
                  backgroundColor: Colors.white24,
                  child: Icon(Icons.star, color: Colors.amber, size: 28),
                ),
                const Gap(14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Direct Captain Booking',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const Gap(2),
                      Text(
                        'Book rides directly with drivers you know and trust!',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Gap(16),

          // Filter Chips
          Row(
            children: [
              _FilterChipItem(
                label: 'All (${allFavs.length})',
                isSelected: _selectedFilter == 'all',
                onTap: () => setState(() => _selectedFilter = 'all'),
              ),
              const Gap(8),
              _FilterChipItem(
                label: 'Available (${availableFavs.length})',
                isSelected: _selectedFilter == 'available',
                activeColor: Colors.green,
                onTap: () => setState(() => _selectedFilter = 'available'),
              ),
              const Gap(8),
              _FilterChipItem(
                label: 'Offline (${offlineFavs.length})',
                isSelected: _selectedFilter == 'offline',
                onTap: () => setState(() => _selectedFilter = 'offline'),
              ),
            ],
          ),
          const Gap(16),

          // Drivers List or Empty State
          if (filteredList.isEmpty)
            _buildEmptyState(context)
          else
            ...filteredList.map((driver) => _buildDriverCard(context, driver)),

          const Gap(20),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Icon(Icons.star_border_rounded, size: 64, color: Colors.grey.shade400),
          const Gap(16),
          const Text(
            'No Favorite Captains Found',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const Gap(8),
          const Text(
            'You can mark drivers as favorite on the rating screen after completing a ride.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  IconData _vehicleTypeIcon(String vehicleType) {
    final lower = vehicleType.toLowerCase();
    if (lower.contains('bike') || lower.contains('moto') || lower.contains('scooter')) {
      return Icons.two_wheeler_rounded;
    }
    if (lower.contains('auto') || lower.contains('rickshaw')) {
      return Icons.electric_rickshaw_rounded;
    }
    return Icons.directions_car_rounded;
  }

  Widget _buildDriverCard(BuildContext context, FavoriteDriverModel driver) {
    final statusColor = driver.isAvailable
        ? Colors.green
        : (driver.isOnline ? Colors.amber.shade800 : Colors.grey);

    final avatarImage = AppImageUtils.getImageProvider(driver.profilePhotoUrl);
    final vehicleTypeLabel = driver.vehicleType.trim().isNotEmpty ? driver.vehicleType.trim() : 'Captain Vehicle';
    final vehicleDetailParts = <String>[
      if (driver.vehicleModel.trim().isNotEmpty) driver.vehicleModel.trim(),
      if (driver.vehicleNumber.trim().isNotEmpty) driver.vehicleNumber.trim(),
    ];
    final vehicleDetailsText = vehicleDetailParts.join(' • ');

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                backgroundImage: avatarImage,
                onBackgroundImageError: avatarImage != null ? (_, _) {} : null,
                child: avatarImage == null
                    ? Text(
                        driver.fullName.isNotEmpty ? driver.fullName[0].toUpperCase() : 'C',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primary),
                      )
                    : null,
              ),
              const Gap(14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            driver.fullName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Gap(8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.circle, size: 8, color: statusColor),
                              const Gap(4),
                              Text(
                                driver.statusText,
                                style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Gap(6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star_rounded, color: Colors.amber, size: 15),
                              const Gap(3),
                              Text(
                                driver.rating.toStringAsFixed(1),
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.secondary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(_vehicleTypeIcon(vehicleTypeLabel), size: 13, color: AppColors.secondary),
                              const Gap(4),
                              Text(
                                vehicleTypeLabel,
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.secondary),
                              ),
                            ],
                          ),
                        ),
                        if (driver.phone.isNotEmpty)
                          Text(driver.phone, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                    if (vehicleDetailsText.isNotEmpty) ...[
                      const Gap(4),
                      Text(
                        vehicleDetailsText,
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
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
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.info_outline, size: 16, color: AppColors.textSecondary),
                label: const Text('Check Status', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                onPressed: () async {
                  final repo = ref.read(rideRepositoryProvider);
                  final res = await repo.checkDriverAvailability(driver.driverId.isNotEmpty ? driver.driverId : driver.id);
                  if (context.mounted) {
                    if (res.isSuccess && res.data != null) {
                      AppSnackBar.showSuccess(
                        context,
                        title: res.data!.driverName,
                        message: res.data!.message.isNotEmpty ? res.data!.message : 'Status checked.',
                      );
                      ref.invalidate(favoriteDriversProvider);
                    } else {
                      AppSnackBar.showError(context, title: 'Availability Check', message: res.message ?? 'Check failed.');
                    }
                  }
                },
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppColors.error),
                    tooltip: 'Remove Favorite',
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Remove Favorite Driver'),
                          content: Text('Are you sure you want to remove ${driver.fullName} from your favorite drivers list?'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.error,
                                minimumSize: const Size(0, 40),
                              ),
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Remove', style: TextStyle(color: Colors.white)),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        final repo = ref.read(rideRepositoryProvider);
                        final res = await repo.removeFavoriteDriver(driver.driverId.isNotEmpty ? driver.driverId : driver.id);
                        if (context.mounted) {
                          if (res.isSuccess) {
                            AppSnackBar.showSuccess(context, title: 'Favorite Removed', message: '${driver.fullName} removed from favorites.');
                            ref.invalidate(favoriteDriversProvider);
                          } else {
                            AppSnackBar.showError(context, title: 'Failed', message: res.message ?? 'Removal failed.');
                          }
                        }
                      }
                    },
                  ),
                  const Gap(4),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: driver.isAvailable ? AppColors.primary : Colors.grey.shade400,
                      minimumSize: const Size(0, 38),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                    icon: Icon(_vehicleTypeIcon(vehicleTypeLabel), size: 16, color: Colors.white),
                    label: Text(
                      driver.isAvailable ? 'Book Ride' : 'Unavailable',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    onPressed: driver.isAvailable
                        ? () {
                            // Set selected favorite driver in provider and navigate back to book
                            ref.read(selectedFavoriteDriverProvider.notifier).state = driver;
                            AppSnackBar.showSuccess(
                              context,
                              title: 'Driver Selected',
                              message: 'Selected ${driver.fullName} for your next booking!',
                            );
                            Navigator.pop(context);
                          }
                        : null,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color? activeColor;
  final VoidCallback onTap;

  const _FilterChipItem({
    required this.label,
    required this.isSelected,
    this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = activeColor ?? AppColors.primary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? color : Colors.grey.shade300),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.textPrimary,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
