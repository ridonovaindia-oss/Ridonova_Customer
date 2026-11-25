import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/spending_summary_model.dart';
import '../data/repositories/ride_repository.dart';

class SpendingFilter {
  final int? year;
  final int? month;

  const SpendingFilter({this.year, this.month});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SpendingFilter &&
          runtimeType == other.runtimeType &&
          year == other.year &&
          month == other.month;

  @override
  int get hashCode => year.hashCode ^ month.hashCode;
}

final spendingSummaryProvider = FutureProvider.family<SpendingSummaryModel, SpendingFilter?>((ref, filter) async {
  final repository = ref.watch(rideRepositoryProvider);
  final response = await repository.getSpendingSummary(
    year: filter?.year,
    month: filter?.month,
  );
  if (response.isSuccess && response.data != null) {
    return response.data!;
  }
  final message = response.message;
  throw Exception((message != null && message.isNotEmpty) ? message : 'Failed to retrieve spending summary');
});
