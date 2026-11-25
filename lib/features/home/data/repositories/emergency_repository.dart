import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/api_service.dart';
import '../models/emergency_contact_model.dart';

final emergencyRepositoryProvider = Provider<EmergencyRepository>((ref) {
  final apiService = ref.watch(apiServiceProvider);
  return EmergencyRepositoryImpl(apiService: apiService);
});

abstract class EmergencyRepository {
  Future<ApiResponse<EmergencyContactsResponseModel>> getEmergencyContacts();
  Future<ApiResponse<EmergencyContactModel>> addEmergencyContact(Map<String, dynamic> data);
  Future<ApiResponse<EmergencyContactModel>> updateEmergencyContact(String id, Map<String, dynamic> data);
  Future<ApiResponse<bool>> deleteEmergencyContact(String id);
  Future<ApiResponse<SosAlertResponseModel>> triggerSos({
    required String rideId,
    required double lat,
    required double lng,
    String? reason,
  });
}

class EmergencyRepositoryImpl implements EmergencyRepository {
  final ApiService apiService;

  EmergencyRepositoryImpl({required this.apiService});

  @override
  Future<ApiResponse<EmergencyContactsResponseModel>> getEmergencyContacts() async {
    return await apiService.get<EmergencyContactsResponseModel>(
      ApiEndpoints.emergencyContacts,
      fromJson: (json) {
        if (json is Map<String, dynamic>) {
          return EmergencyContactsResponseModel.fromJson(json);
        }
        return const EmergencyContactsResponseModel(contacts: [], total: 0);
      },
    );
  }

  @override
  Future<ApiResponse<EmergencyContactModel>> addEmergencyContact(Map<String, dynamic> data) async {
    return await apiService.post<EmergencyContactModel>(
      ApiEndpoints.emergencyContacts,
      data: data,
      fromJson: (json) {
        if (json is Map<String, dynamic>) {
          final root = json['data'] is Map<String, dynamic>
              ? json['data'] as Map<String, dynamic>
              : json;
          final contactData = root['contact'] is Map<String, dynamic>
              ? root['contact'] as Map<String, dynamic>
              : root;
          return EmergencyContactModel.fromJson(contactData);
        }
        return EmergencyContactModel(id: '', name: '', phone: '', formattedPhone: '');
      },
    );
  }

  @override
  Future<ApiResponse<EmergencyContactModel>> updateEmergencyContact(
    String id,
    Map<String, dynamic> data,
  ) async {
    return await apiService.put<EmergencyContactModel>(
      ApiEndpoints.emergencyContactDetail(id),
      data: data,
      fromJson: (json) {
        if (json is Map<String, dynamic>) {
          final root = json['data'] is Map<String, dynamic>
              ? json['data'] as Map<String, dynamic>
              : json;
          final contactData = root['contact'] is Map<String, dynamic>
              ? root['contact'] as Map<String, dynamic>
              : root;
          return EmergencyContactModel.fromJson(contactData);
        }
        return EmergencyContactModel(id: id, name: '', phone: '', formattedPhone: '');
      },
    );
  }

  @override
  Future<ApiResponse<bool>> deleteEmergencyContact(String id) async {
    return await apiService.delete<bool>(
      ApiEndpoints.emergencyContactDetail(id),
      fromJson: (json) {
        if (json is Map<String, dynamic>) {
          return json['success'] ?? true;
        }
        return true;
      },
    );
  }

  @override
  Future<ApiResponse<SosAlertResponseModel>> triggerSos({
    required String rideId,
    required double lat,
    required double lng,
    String? reason,
  }) async {
    final body = {
      'lat': lat,
      'lng': lng,
      'reason': reason ?? 'Emergency SOS triggered by passenger',
    };

    return await apiService.post<SosAlertResponseModel>(
      ApiEndpoints.triggerSos(rideId),
      data: body,
      fromJson: (json) {
        if (json is Map<String, dynamic>) {
          return SosAlertResponseModel.fromJson(json);
        }
        return const SosAlertResponseModel(alertId: 'SOS-ACTIVE', contactsNotified: 0);
      },
    );
  }
}

