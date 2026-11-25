import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/support_model.dart';
import '../data/repositories/ride_repository.dart';

final supportCategoriesProvider = FutureProvider<SupportCategoriesResponse>((ref) async {
  final repository = ref.watch(rideRepositoryProvider);
  final response = await repository.getSupportCategories();
  if (response.isSuccess && response.data != null) {
    return response.data!;
  }
  return SupportCategoriesResponse(totalCategories: 0, categories: [], faqs: []);
});

final supportTicketsProvider = FutureProvider<List<SupportTicketModel>>((ref) async {
  final repository = ref.watch(rideRepositoryProvider);
  final response = await repository.getSupportTickets();
  if (response.isSuccess && response.data != null) {
    return response.data!;
  }
  return [];
});

final ticketDetailProvider = FutureProvider.family<SupportTicketModel, String>((ref, ticketId) async {
  final repository = ref.watch(rideRepositoryProvider);
  final response = await repository.getSupportTicketDetail(ticketId);
  if (response.isSuccess && response.data != null) {
    return response.data!;
  }
  throw Exception(response.message != null && response.message!.isNotEmpty ? response.message : 'Failed to fetch ticket details');
});
