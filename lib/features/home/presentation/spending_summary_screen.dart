import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../core/constants/app_colors.dart';
import '../data/models/spending_summary_model.dart';
import '../providers/spending_provider.dart';

class SpendingSummaryScreen extends ConsumerStatefulWidget {
  const SpendingSummaryScreen({super.key});

  @override
  ConsumerState<SpendingSummaryScreen> createState() => _SpendingSummaryScreenState();
}

class _SpendingSummaryScreenState extends ConsumerState<SpendingSummaryScreen> {
  int? _selectedYear;
  int? _selectedMonth;

  static const List<String> _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  SpendingFilter? get _activeFilter {
    if (_selectedYear == null && _selectedMonth == null) return null;
    return SpendingFilter(year: _selectedYear, month: _selectedMonth);
  }

  void _changeMonth(int delta, SpendingPeriodModel? currentPeriod) {
    int year = _selectedYear ?? currentPeriod?.year ?? DateTime.now().year;
    int month = _selectedMonth ?? currentPeriod?.monthIndex ?? DateTime.now().month;

    month += delta;
    if (month > 12) {
      month = 1;
      year++;
    } else if (month < 1) {
      month = 12;
      year--;
    }

    setState(() {
      _selectedYear = year;
      _selectedMonth = month;
    });
  }

  Future<void> _showMonthYearPicker(BuildContext context, SpendingPeriodModel? currentPeriod) async {
    int tempYear = _selectedYear ?? currentPeriod?.year ?? DateTime.now().year;
    int tempMonth = _selectedMonth ?? currentPeriod?.monthIndex ?? DateTime.now().month;

    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setPickerState) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Select Month & Year',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const Divider(),
                  const Gap(10),
                  // Year Selection Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Year:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      DropdownButton<int>(
                        value: tempYear,
                        items: List.generate(7, (i) => 2024 + i).map((y) {
                          return DropdownMenuItem<int>(
                            value: y,
                            child: Text('$y', style: const TextStyle(fontWeight: FontWeight.w600)),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setPickerState(() => tempYear = val);
                          }
                        },
                      ),
                    ],
                  ),
                  const Gap(12),
                  const Text('Month:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const Gap(10),
                  // Month Grid
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 2.5,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: 12,
                    itemBuilder: (context, index) {
                      final mIndex = index + 1;
                      final isSelected = tempMonth == mIndex;
                      return ChoiceChip(
                        label: Center(
                          child: Text(
                            _months[index].substring(0, 3),
                            style: TextStyle(
                              color: isSelected ? Colors.white : AppColors.textPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: AppColors.primary,
                        backgroundColor: Colors.grey.shade100,
                        onSelected: (selected) {
                          if (selected) {
                            setPickerState(() => tempMonth = mIndex);
                          }
                        },
                      );
                    },
                  ),
                  const Gap(20),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        setState(() {
                          _selectedYear = tempYear;
                          _selectedMonth = tempMonth;
                        });
                        Navigator.pop(ctx);
                      },
                      child: const Text('Apply Filter', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final spendingAsync = ref.watch(spendingSummaryProvider(_activeFilter));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Spending Summary',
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
              ref.invalidate(spendingSummaryProvider(_activeFilter));
            },
          ),
        ],
      ),
      body: spendingAsync.when(
        data: (summary) => _buildSpendingContent(context, summary),
        loading: () => const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: AppColors.primary),
              Gap(16),
              Text('Fetching spending summary...', style: TextStyle(color: AppColors.textSecondary)),
            ],
          ),
        ),
        error: (err, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: AppColors.error, size: 60),
                const Gap(16),
                Text(
                  'Failed to load spending summary',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                const Gap(8),
                Text(
                  err.toString().replaceAll('Exception: ', ''),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const Gap(20),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  label: const Text('Try Again', style: TextStyle(color: Colors.white)),
                  onPressed: () {
                    ref.invalidate(spendingSummaryProvider(_activeFilter));
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSpendingContent(BuildContext context, SpendingSummaryModel summary) {
    final period = summary.period;
    final monthly = summary.monthly;
    final yearly = summary.yearly;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(spendingSummaryProvider(_activeFilter));
      },
      child: ListView(
        padding: const EdgeInsets.all(20),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          // 1. Month-Year Navigation Selector
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 3)),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left, size: 28, color: AppColors.primary),
                  onPressed: () => _changeMonth(-1, period),
                ),
                GestureDetector(
                  onTap: () => _showMonthYearPicker(context, period),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_month, color: AppColors.primary, size: 20),
                      const Gap(8),
                      Text(
                        period.label.isNotEmpty ? period.label : '${period.month} ${period.year}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                      const Gap(4),
                      const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right, size: 28, color: AppColors.primary),
                  onPressed: () => _changeMonth(1, period),
                ),
              ],
            ),
          ),
          const Gap(16),

          // 2. Monthly Expense Hero Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F2B5C), AppColors.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppColors.secondary.withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${period.month} Expenses',
                      style: const TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.directions_car, color: Colors.white, size: 14),
                          const Gap(4),
                          Text(
                            '${monthly.totalRides} Rides',
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Gap(10),
                Text(
                  monthly.formattedTotalSpent,
                  style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                ),
                const Gap(16),
                const Divider(color: Colors.white24, height: 1),
                const Gap(16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Avg. Fare / Ride', style: TextStyle(color: Colors.white70, fontSize: 12)),
                          const Gap(2),
                          Text(
                            monthly.formattedAverageFare,
                            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 30, color: Colors.white24),
                    const Gap(16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Total Saved', style: TextStyle(color: Colors.white70, fontSize: 12)),
                          const Gap(2),
                          Text(
                            monthly.formattedSavings,
                            style: const TextStyle(color: Colors.lightGreenAccent, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (monthly.savedWithDiscounts > 0) ...[
                  const Gap(14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.local_offer, color: Colors.greenAccent, size: 16),
                        const Gap(8),
                        Expanded(
                          child: Text(
                            'You saved ${monthly.formattedSavings} with promo discounts in ${period.month}!',
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Gap(20),

          // 3. Payment Methods Breakdown Card
          _buildPaymentBreakdownCard(monthly.paymentBreakdown),
          const Gap(20),

          // 4. Past 6-Months Trend Chart
          _buildMonthlyTrendChart(summary.monthlyTrend, period),
          const Gap(20),

          // 5. Yearly Summary Overview Card
          _buildYearlyOverviewCard(yearly),
          const Gap(30),
        ],
      ),
    );
  }

  Widget _buildPaymentBreakdownCard(Map<String, PaymentBreakdownItemModel> breakdown) {
    final upi = breakdown['upi'] ?? PaymentBreakdownItemModel(amount: 0, formattedAmount: '₹ 0.00', count: 0, percentage: 0);
    final cash = breakdown['cash'] ?? PaymentBreakdownItemModel(amount: 0, formattedAmount: '₹ 0.00', count: 0, percentage: 0);
    final card = breakdown['card'] ?? PaymentBreakdownItemModel(amount: 0, formattedAmount: '₹ 0.00', count: 0, percentage: 0);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.pie_chart_outline, color: AppColors.primary, size: 22),
                  Gap(8),
                  Text(
                    'Payment Mode Breakdown',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('Monthly', style: TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const Gap(16),

          // Stacked Visual Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 12,
              child: Row(
                children: [
                  if (upi.percentage > 0)
                    Expanded(
                      flex: (upi.percentage * 10).toInt().clamp(1, 1000),
                      child: Container(color: Colors.indigo),
                    ),
                  if (cash.percentage > 0)
                    Expanded(
                      flex: (cash.percentage * 10).toInt().clamp(1, 1000),
                      child: Container(color: Colors.green),
                    ),
                  if (card.percentage > 0)
                    Expanded(
                      flex: (card.percentage * 10).toInt().clamp(1, 1000),
                      child: Container(color: Colors.orange),
                    ),
                  if (upi.percentage <= 0 && cash.percentage <= 0 && card.percentage <= 0)
                    Expanded(child: Container(color: Colors.grey.shade300)),
                ],
              ),
            ),
          ),
          const Gap(16),

          // Detailed Breakdown Rows
          _PaymentModeRow(
            title: 'UPI / Online Payment',
            subtitle: '${upi.count} Rides',
            amount: upi.formattedAmount,
            percentage: '${upi.percentage.toStringAsFixed(1)}%',
            color: Colors.indigo,
            icon: Icons.qr_code_2,
          ),
          const Divider(height: 16),
          _PaymentModeRow(
            title: 'Cash Payment',
            subtitle: '${cash.count} Rides',
            amount: cash.formattedAmount,
            percentage: '${cash.percentage.toStringAsFixed(1)}%',
            color: Colors.green,
            icon: Icons.payments_outlined,
          ),
          if (card.count > 0 || card.amount > 0) ...[
            const Divider(height: 16),
            _PaymentModeRow(
              title: 'Card Payment',
              subtitle: '${card.count} Rides',
              amount: card.formattedAmount,
              percentage: '${card.percentage.toStringAsFixed(1)}%',
              color: Colors.orange,
              icon: Icons.credit_card,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMonthlyTrendChart(List<MonthlyTrendItemModel> trend, SpendingPeriodModel currentPeriod) {
    if (trend.isEmpty) return const SizedBox.shrink();

    // Find max value for scaling bar heights
    final maxSpent = trend.fold<double>(0.0, (max, item) => item.totalSpent > max ? item.totalSpent : max);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.bar_chart_rounded, color: AppColors.primary, size: 22),
              Gap(8),
              Text(
                'Past 6-Months Spending Trend',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
            ],
          ),
          const Gap(20),
          SizedBox(
            height: 160,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: trend.reversed.map((item) {
                final heightFactor = maxSpent > 0 ? (item.totalSpent / maxSpent) : 0.0;
                final isCurrent = item.year == currentPeriod.year &&
                    (item.monthShort.toLowerCase().contains(currentPeriod.month.substring(0, 3).toLowerCase()) ||
                        item.month.toLowerCase().contains(currentPeriod.month.toLowerCase()));

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedYear = item.year;
                      // Extract month index from trend
                      final monthNames = [
                        'jan', 'feb', 'mar', 'apr', 'may', 'jun',
                        'jul', 'aug', 'sep', 'oct', 'nov', 'dec'
                      ];
                      final idx = monthNames.indexWhere((m) => item.monthShort.toLowerCase().startsWith(m));
                      if (idx != -1) {
                        _selectedMonth = idx + 1;
                      }
                    });
                  },
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '₹${(item.totalSpent / 1000).toStringAsFixed(1)}k',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isCurrent ? AppColors.primary : AppColors.textSecondary,
                        ),
                      ),
                      const Gap(6),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: 28,
                        height: (100 * heightFactor).clamp(12.0, 100.0),
                        decoration: BoxDecoration(
                          color: isCurrent ? AppColors.primary : AppColors.primary.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const Gap(8),
                      Text(
                        item.monthShort,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                          color: isCurrent ? AppColors.primary : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildYearlyOverviewCard(YearlySpendingModel yearly) {
    final upi = yearly.paymentBreakdown['upi'];
    final cash = yearly.paymentBreakdown['cash'];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.stars_rounded, color: Colors.amber, size: 22),
                  const Gap(8),
                  Text(
                    'Year ${yearly.year} Overview',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Yearly Total',
                  style: TextStyle(color: Colors.amber.shade900, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const Gap(16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total Annual Spend', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    const Gap(4),
                    Text(
                      yearly.formattedTotalSpent,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total Annual Rides', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    const Gap(4),
                    Text(
                      '${yearly.totalRides} Rides',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Gap(14),
          const Divider(height: 1),
          const Gap(14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Avg. Monthly Spend', style: TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w500)),
              Text(
                yearly.formattedAverageMonthlySpend,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
            ],
          ),
          if (upi != null || cash != null) ...[
            const Gap(12),
            Row(
              children: [
                if (upi != null)
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.indigo.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('UPI Total', style: TextStyle(fontSize: 11, color: Colors.indigo, fontWeight: FontWeight.bold)),
                          Text(upi.formattedAmount, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                if (upi != null && cash != null) const Gap(10),
                if (cash != null)
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Cash Total', style: TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.bold)),
                          Text(cash.formattedAmount, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PaymentModeRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final String amount;
  final String percentage;
  final Color color;
  final IconData icon;

  const _PaymentModeRow({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.percentage,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const Gap(12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary)),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(amount, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary)),
            Text(percentage, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.bold)),
          ],
        ),
      ],
    );
  }
}

extension ColorUtils on Colors {
  static const Color emeraldGreen = Color(0xFF10B981);
}
