class SpendingPeriodModel {
  final String month;
  final int monthIndex;
  final int year;
  final String label;

  SpendingPeriodModel({
    required this.month,
    required this.monthIndex,
    required this.year,
    required this.label,
  });

  factory SpendingPeriodModel.fromJson(Map<String, dynamic> json) {
    return SpendingPeriodModel(
      month: json['month']?.toString() ?? '',
      monthIndex: (json['monthIndex'] as num?)?.toInt() ?? 0,
      year: (json['year'] as num?)?.toInt() ?? 0,
      label: json['label']?.toString() ?? '',
    );
  }
}

class PaymentBreakdownItemModel {
  final double amount;
  final String formattedAmount;
  final int count;
  final double percentage;

  PaymentBreakdownItemModel({
    required this.amount,
    required this.formattedAmount,
    required this.count,
    required this.percentage,
  });

  factory PaymentBreakdownItemModel.fromJson(Map<String, dynamic> json) {
    return PaymentBreakdownItemModel(
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      formattedAmount: json['formattedAmount']?.toString() ?? '₹ 0.00',
      count: (json['count'] ?? json['ridesCount'] as num?)?.toInt() ?? 0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class MonthlySpendingModel {
  final double totalSpent;
  final String formattedTotalSpent;
  final int totalRides;
  final double averageFarePerRide;
  final String formattedAverageFare;
  final double savedWithDiscounts;
  final String formattedSavings;
  final Map<String, PaymentBreakdownItemModel> paymentBreakdown;

  MonthlySpendingModel({
    required this.totalSpent,
    required this.formattedTotalSpent,
    required this.totalRides,
    required this.averageFarePerRide,
    required this.formattedAverageFare,
    required this.savedWithDiscounts,
    required this.formattedSavings,
    required this.paymentBreakdown,
  });

  factory MonthlySpendingModel.fromJson(Map<String, dynamic> json) {
    final pbRaw = json['paymentBreakdown'] as Map<String, dynamic>? ?? {};
    final pbMap = pbRaw.map(
      (key, value) => MapEntry(
        key,
        PaymentBreakdownItemModel.fromJson(value is Map<String, dynamic> ? value : {}),
      ),
    );

    return MonthlySpendingModel(
      totalSpent: (json['totalSpent'] as num?)?.toDouble() ?? 0.0,
      formattedTotalSpent: json['formattedTotalSpent']?.toString() ?? '₹ 0.00',
      totalRides: (json['totalRides'] as num?)?.toInt() ?? 0,
      averageFarePerRide: (json['averageFarePerRide'] as num?)?.toDouble() ?? 0.0,
      formattedAverageFare: json['formattedAverageFare']?.toString() ?? '₹ 0.00',
      savedWithDiscounts: (json['savedWithDiscounts'] as num?)?.toDouble() ?? 0.0,
      formattedSavings: json['formattedSavings']?.toString() ?? '₹ 0.00',
      paymentBreakdown: pbMap,
    );
  }
}

class YearlySpendingModel {
  final int year;
  final double totalSpent;
  final String formattedTotalSpent;
  final int totalRides;
  final double averageMonthlySpend;
  final String formattedAverageMonthlySpend;
  final Map<String, PaymentBreakdownItemModel> paymentBreakdown;

  YearlySpendingModel({
    required this.year,
    required this.totalSpent,
    required this.formattedTotalSpent,
    required this.totalRides,
    required this.averageMonthlySpend,
    required this.formattedAverageMonthlySpend,
    required this.paymentBreakdown,
  });

  factory YearlySpendingModel.fromJson(Map<String, dynamic> json) {
    final pbRaw = json['paymentBreakdown'] as Map<String, dynamic>? ?? {};
    final pbMap = pbRaw.map(
      (key, value) => MapEntry(
        key,
        PaymentBreakdownItemModel.fromJson(value is Map<String, dynamic> ? value : {}),
      ),
    );

    return YearlySpendingModel(
      year: (json['year'] as num?)?.toInt() ?? 0,
      totalSpent: (json['totalSpent'] as num?)?.toDouble() ?? 0.0,
      formattedTotalSpent: json['formattedTotalSpent']?.toString() ?? '₹ 0.00',
      totalRides: (json['totalRides'] as num?)?.toInt() ?? 0,
      averageMonthlySpend: (json['averageMonthlySpend'] as num?)?.toDouble() ?? 0.0,
      formattedAverageMonthlySpend: json['formattedAverageMonthlySpend']?.toString() ?? '₹ 0.00',
      paymentBreakdown: pbMap,
    );
  }
}

class MonthlyTrendItemModel {
  final String month;
  final String monthShort;
  final int year;
  final double totalSpent;
  final int ridesCount;
  final String formattedSpent;

  MonthlyTrendItemModel({
    required this.month,
    required this.monthShort,
    required this.year,
    required this.totalSpent,
    required this.ridesCount,
    required this.formattedSpent,
  });

  factory MonthlyTrendItemModel.fromJson(Map<String, dynamic> json) {
    return MonthlyTrendItemModel(
      month: json['month']?.toString() ?? '',
      monthShort: json['monthShort']?.toString() ?? '',
      year: (json['year'] as num?)?.toInt() ?? 0,
      totalSpent: (json['totalSpent'] as num?)?.toDouble() ?? 0.0,
      ridesCount: (json['ridesCount'] as num?)?.toInt() ?? 0,
      formattedSpent: json['formattedSpent']?.toString() ?? '₹ 0.00',
    );
  }
}

class SpendingSummaryModel {
  final SpendingPeriodModel period;
  final MonthlySpendingModel monthly;
  final YearlySpendingModel yearly;
  final Map<String, PaymentBreakdownItemModel> paymentBreakdown;
  final double monthlyTotalSpent;
  final int monthlyTotalRides;
  final double yearlyTotalSpent;
  final int yearlyTotalRides;
  final String currency;
  final String currencySymbol;
  final List<MonthlyTrendItemModel> monthlyTrend;

  SpendingSummaryModel({
    required this.period,
    required this.monthly,
    required this.yearly,
    required this.paymentBreakdown,
    required this.monthlyTotalSpent,
    required this.monthlyTotalRides,
    required this.yearlyTotalSpent,
    required this.yearlyTotalRides,
    required this.currency,
    required this.currencySymbol,
    required this.monthlyTrend,
  });

  factory SpendingSummaryModel.fromJson(Map<String, dynamic> json) {
    final pbRaw = json['paymentBreakdown'] as Map<String, dynamic>? ?? {};
    final pbMap = pbRaw.map(
      (key, value) => MapEntry(
        key,
        PaymentBreakdownItemModel.fromJson(value is Map<String, dynamic> ? value : {}),
      ),
    );

    final trendList = json['monthlyTrend'] as List? ?? [];

    return SpendingSummaryModel(
      period: SpendingPeriodModel.fromJson(json['period'] is Map<String, dynamic> ? json['period'] : {}),
      monthly: MonthlySpendingModel.fromJson(json['monthly'] is Map<String, dynamic> ? json['monthly'] : {}),
      yearly: YearlySpendingModel.fromJson(json['yearly'] is Map<String, dynamic> ? json['yearly'] : {}),
      paymentBreakdown: pbMap,
      monthlyTotalSpent: (json['monthlyTotalSpent'] as num?)?.toDouble() ?? 0.0,
      monthlyTotalRides: (json['monthlyTotalRides'] as num?)?.toInt() ?? 0,
      yearlyTotalSpent: (json['yearlyTotalSpent'] as num?)?.toDouble() ?? 0.0,
      yearlyTotalRides: (json['yearlyTotalRides'] as num?)?.toInt() ?? 0,
      currency: json['currency']?.toString() ?? 'INR',
      currencySymbol: json['currencySymbol']?.toString() ?? '₹',
      monthlyTrend: trendList.map((e) => MonthlyTrendItemModel.fromJson(e is Map<String, dynamic> ? e : {})).toList(),
    );
  }
}
