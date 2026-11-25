import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/referral_model.dart';
import '../data/repositories/ride_repository.dart';

final referralDetailsProvider = FutureProvider<ReferralResponseModel>((ref) async {
  final repository = ref.watch(rideRepositoryProvider);
  final response = await repository.getReferralDetails();
  if (response.isSuccess && response.data != null) {
    return response.data!;
  }
  throw Exception(response.message != null && response.message!.isNotEmpty ? response.message : 'Failed to load referral details');
});
