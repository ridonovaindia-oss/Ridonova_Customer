import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../../core/constants/app_colors.dart';
import '../spending_summary_screen.dart';
import '../favorite_drivers_screen.dart';
import '../referral_screen.dart';
import '../support/help_support_screen.dart';

class AllServicesTab extends ConsumerWidget {
  const AllServicesTab({super.key});

  void _showServiceDetailBottomSheet(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required String baseFare,
    required String eta,
    required List<String> features,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top drag handle bar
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
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(icon, color: color, size: 32),
                  ),
                  const Gap(16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                        const Gap(2),
                        Text(
                          subtitle,
                          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Gap(20),
              const Divider(height: 1),
              const Gap(20),
              // Info Cards Row wrapped in Expanded to prevent right overflow
              Row(
                children: [
                  Expanded(child: _InfoCard(label: 'Base Fare', value: baseFare)),
                  const Gap(8),
                  Expanded(child: _InfoCard(label: 'Avg. ETA', value: eta)),
                  const Gap(8),
                  Expanded(child: _InfoCard(label: 'Safety', value: '100% Insured')),
                ],
              ),
              const Gap(24),
              const Text(
                'Service Features & Benefits',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const Gap(14),
              ...features.map(
                (feature) => Padding(
                  padding: const EdgeInsets.only(bottom: 10.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.check, color: Color(0xFF10B981), size: 14),
                      ),
                      const Gap(12),
                      Expanded(
                        child: Text(
                          feature,
                          style: const TextStyle(fontSize: 14, height: 1.3, color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Gap(28),
              // Replaced Book Button with Close Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: BorderSide(color: Colors.grey.shade300),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Close',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const Gap(10),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'All Services',
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w800, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          children: [
            // Top App Promotion Banner
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, 4)),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'SPECIAL OFFER',
                            style: TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w900),
                          ),
                        ),
                        const Gap(8),
                        const Text(
                          'Save 50% on Daily Rides',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
                        ),
                        const Gap(4),
                        Text(
                          'Use coupon FIRST50 on Bikes, Autos & Cabs',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const Gap(12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.local_offer_rounded, color: Color(0xFFFBBF24), size: 28),
                  ),
                ],
              ),
            ),

            const Gap(24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Daily Commute',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                ),
                Text(
                  '4 Available',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
              ],
            ),
            const Gap(12),
            Row(
              children: [
                Expanded(
                  child: _ServiceItemCard(
                    title: 'Bike Ride',
                    subtitle: 'Fastest & cheapest',
                    badge: '⚡ FASTEST',
                    badgeColor: const Color(0xFF16A34A),
                    icon: Icons.two_wheeler_rounded,
                    color: AppColors.primary,
                    onTap: () => _showServiceDetailBottomSheet(
                      context,
                      title: 'Bike Ride',
                      subtitle: 'Fastest & cheapest daily commute',
                      icon: Icons.two_wheeler_rounded,
                      color: AppColors.primary,
                      baseFare: '₹20 + ₹10/km',
                      eta: '2 mins away',
                      features: [
                        'Beat heavy traffic instantly',
                        'Sanitized helmet provided for rider',
                        'Experienced & verified captains',
                        'Lowest fare guaranteed for daily commute',
                      ],
                    ),
                  ),
                ),
                const Gap(14),
                Expanded(
                  child: _ServiceItemCard(
                    title: 'Auto Ride',
                    subtitle: 'At your doorstep',
                    badge: '🔥 POPULAR',
                    badgeColor: const Color(0xFFEA580C),
                    icon: Icons.electric_rickshaw_rounded,
                    color: AppColors.secondary,
                    onTap: () => _showServiceDetailBottomSheet(
                      context,
                      title: 'Auto Ride',
                      subtitle: 'Convenient auto at your doorstep',
                      icon: Icons.electric_rickshaw_rounded,
                      color: AppColors.secondary,
                      baseFare: '₹35 + ₹14/km',
                      eta: '3 mins away',
                      features: [
                        'Doorstep pickup and drop',
                        'Spacious comfortable seating for up to 3',
                        'No bargaining, transparent meter pricing',
                        'Weather-protected commute',
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const Gap(14),
            Row(
              children: [
                Expanded(
                  child: _ServiceItemCard(
                    title: 'Cab Economy',
                    subtitle: 'AC cars for comfort',
                    badge: '❄️ AC COMFORT',
                    badgeColor: const Color(0xFF2563EB),
                    icon: Icons.local_taxi_rounded,
                    color: Colors.blueAccent,
                    onTap: () => _showServiceDetailBottomSheet(
                      context,
                      title: 'Cab Economy',
                      subtitle: 'Affordable AC cars for comfort',
                      icon: Icons.local_taxi_rounded,
                      color: Colors.blueAccent,
                      baseFare: '₹60 + ₹18/km',
                      eta: '4 mins away',
                      features: [
                        'Comfortable AC hatchbacks & sedans',
                        'Top-rated professional drivers',
                        'Music system & mobile chargers included',
                        'Ideal for luggage & family travel',
                      ],
                    ),
                  ),
                ),
                const Gap(14),
                Expanded(
                  child: _ServiceItemCard(
                    title: 'Cab Premium',
                    subtitle: 'Luxury sedans & SUVs',
                    badge: '✨ LUXURY',
                    badgeColor: const Color(0xFF7C3AED),
                    icon: Icons.car_rental_rounded,
                    color: Colors.purple,
                    onTap: () => _showServiceDetailBottomSheet(
                      context,
                      title: 'Cab Premium',
                      subtitle: 'Top-tier luxury sedans & SUVs',
                      icon: Icons.car_rental_rounded,
                      color: Colors.purple,
                      baseFare: '₹120 + ₹25/km',
                      eta: '5 mins away',
                      features: [
                        'Luxury vehicles (Honda City, Innova, etc.)',
                        'Chauffeur-driven executive ride',
                        'Extra legroom & premium leather interiors',
                        'Complimentary bottled water',
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const Gap(28),
            const Text(
              'Preferred Captains',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
            ),
            const Gap(12),
            _ServiceBannerCard(
              title: 'Favorite Captains',
              subtitle: 'View live availability & request rides directly from your favorite drivers',
              icon: Icons.star_rounded,
              badge: 'Direct Booking',
              onTap: () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FavoriteDriversScreen()));
              },
            ),
            const Gap(28),
            const Text(
              'Rewards & Offers',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
            ),
            const Gap(12),
            _ServiceBannerCard(
              title: 'Refer & Earn ₹100',
              subtitle: 'Invite friends to Ridonova! Your friend gets ₹50 off and you earn ₹100',
              icon: Icons.card_giftcard,
              badge: 'Earn Rewards',
              onTap: () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ReferralScreen()));
              },
            ),
            const Gap(12),
            _ServiceBannerCard(
              title: 'Spending Summary',
              subtitle: 'Track monthly & yearly expenses, payment breakdown & savings',
              icon: Icons.analytics_outlined,
              badge: 'Insights',
              onTap: () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SpendingSummaryScreen()));
              },
            ),
            const Gap(12),
            _ServiceBannerCard(
              title: '24/7 Support & Help',
              subtitle: 'Report issues, view FAQs & chat with instant AI Assistant or live agent',
              icon: Icons.headset_mic_outlined,
              badge: 'Support 24/7',
              onTap: () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HelpSupportScreen()));
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String label;
  final String value;

  const _InfoCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
            textAlign: TextAlign.center,
          ),
          const Gap(4),
          Text(
            value,
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _ServiceItemCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String? badge;
  final Color? badgeColor;
  final VoidCallback onTap;

  const _ServiceItemCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.badge,
    this.badgeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: color, size: 26),
                ),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: (badgeColor ?? color).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badge!,
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        color: badgeColor ?? color,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
              ],
            ),
            const Gap(14),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.textPrimary),
            ),
            const Gap(3),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceBannerCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final String badge;
  final VoidCallback onTap;

  const _ServiceBannerCard({required this.title, required this.subtitle, required this.icon, required this.badge, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AppColors.secondary, Color(0xFF1B498F)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8)),
                    child: Text(
                      badge,
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const Gap(10),
                  Text(
                    title,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Gap(4),
                  Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
            const Gap(12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle),
              child: Icon(icon, color: Colors.white, size: 36),
            ),
          ],
        ),
      ),
    );
  }
}
