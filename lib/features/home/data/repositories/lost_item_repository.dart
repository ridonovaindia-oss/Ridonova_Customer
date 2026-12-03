import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/api_service.dart';
import '../models/lost_item_model.dart';

final lostItemRepositoryProvider = Provider<LostItemRepository>((ref) {
  final apiService = ref.watch(apiServiceProvider);
  return LostItemRepositoryImpl(apiService: apiService);
});

abstract class LostItemRepository {
  Future<ApiResponse<LostItemModel>> reportLostItem({
    required String rideId,
    required String description,
    String? category,
    String? contactPhone,
  });

  Future<ApiResponse<List<LostItemModel>>> getLostItems();

  Future<ApiResponse<LostItemModel>> confirmItemReturned({
    required String lostItemId,
    String? note,
  });
}

class LostItemRepositoryImpl implements LostItemRepository {
  final ApiService apiService;

  LostItemRepositoryImpl({required this.apiService});

  @override
  Future<ApiResponse<LostItemModel>> reportLostItem({
    required String rideId,
    required String description,
    String? category,
    String? contactPhone,
  }) async {
    final payload = <String, dynamic>{
      'description': description.trim(),
      'category': category ?? 'other',
      if (contactPhone != null && contactPhone.trim().isNotEmpty)
        'contactPhone': contactPhone.trim(),
    };

    return await apiService.post<LostItemModel>(
      ApiEndpoints.riderReportLostItem(rideId),
      data: payload,
      fromJson: (json) {
        if (json is Map<String, dynamic>) {
          if (json['data'] is Map<String, dynamic>) {
            return LostItemModel.fromJson(json['data'] as Map<String, dynamic>);
          }
          return LostItemModel.fromJson(json);
        }
        return LostItemModel(
          id: '',
          rideId: rideId,
          description: description,
        );
      },
    );
  }

  @override
  Future<ApiResponse<List<LostItemModel>>> getLostItems() async {
    return await apiService.get<List<LostItemModel>>(
      ApiEndpoints.riderLostItems,
      fromJson: (json) {
        List rawList = [];
        if (json is Map<String, dynamic>) {
          final dataField = json['data'];
          if (dataField is Map && dataField['items'] is List) {
            rawList = dataField['items'] as List;
          } else if (dataField is List) {
            rawList = dataField;
          } else if (json['items'] is List) {
            rawList = json['items'] as List;
          }
        } else if (json is List) {
          rawList = json;
        }

        return rawList
            .whereType<Map<String, dynamic>>()
            .map((item) => LostItemModel.fromJson(item))
            .toList();
      },
    );
  }

  @override
  Future<ApiResponse<LostItemModel>> confirmItemReturned({
    required String lostItemId,
    String? note,
  }) async {
    return await apiService.post<LostItemModel>(
      ApiEndpoints.riderConfirmLostItemReturn(lostItemId),
      data: {
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
      fromJson: (json) {
        if (json is Map<String, dynamic>) {
          if (json['data'] is Map<String, dynamic>) {
            return LostItemModel.fromJson(json['data'] as Map<String, dynamic>);
          }
          return LostItemModel.fromJson(json);
        }
        return LostItemModel(
          id: lostItemId,
          rideId: '',
          description: '',
          status: LostItemStatus.returned,
        );
      },
    );
  }
}
