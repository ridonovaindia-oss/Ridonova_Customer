import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/promo_model.dart';
import '../data/repositories/ride_repository.dart';

class PromoFilter {
  final double? fare;
  final String? vehicleType;

  const PromoFilter({this.fare, this.vehicleType});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PromoFilter && runtimeType == other.runtimeType && fare == other.fare && vehicleType == other.vehicleType;

  @override
  int get hashCode => fare.hashCode ^ vehicleType.hashCode;
}

/// autoDispose: fetch fresh offers every time the sheet opens, so a coupon issued meanwhile is not missed
final promosCatalogProvider = FutureProvider.autoDispose.family<PromoCatalogResponse, PromoFilter?>((ref, filter) async {
  final repository = ref.watch(rideRepositoryProvider);
  final response = await repository.getPromosCatalog(
    fare: filter?.fare,
    vehicleType: filter?.vehicleType,
  );
  if (response.isSuccess && response.data != null) {
    return response.data!;
  }
  return PromoCatalogResponse(total: 0, promos: []);
});
