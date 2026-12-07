import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/favorite_driver_model.dart';
import '../data/repositories/ride_repository.dart';

final favoriteDriversProvider = FutureProvider.autoDispose<FavoriteDriversListResponse>((ref) async {
  final repository = ref.watch(rideRepositoryProvider);
  final response = await repository.getFavoriteDrivers();
  if (response.isSuccess && response.data != null) {
    return response.data!;
  }
  return FavoriteDriversListResponse(total: 0, totalFavorites: 0, availableCount: 0, favorites: []);
});

final selectedFavoriteDriverProvider = StateProvider<FavoriteDriverModel?>((ref) => null);
