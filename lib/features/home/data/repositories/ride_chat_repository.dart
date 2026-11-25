import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/api_service.dart';
import '../models/ride_chat_model.dart';

final rideChatRepositoryProvider = Provider<RideChatRepository>((ref) {
  final apiService = ref.watch(apiServiceProvider);
  return RideChatRepositoryImpl(apiService: apiService);
});

abstract class RideChatRepository {
  Future<ApiResponse<RideChatHistoryResponse>> getChatHistory(String rideId);
  Future<ApiResponse<ChatMessageModel>> sendMessage(String rideId, String text);
  Future<ApiResponse<bool>> markAsRead(String rideId);
}

class RideChatRepositoryImpl implements RideChatRepository {
  final ApiService apiService;

  RideChatRepositoryImpl({required this.apiService});

  @override
  Future<ApiResponse<RideChatHistoryResponse>> getChatHistory(String rideId) async {
    final response = await apiService.get<dynamic>(
      ApiEndpoints.rideChat(rideId),
      fromJson: (json) => json,
    );

    if (!response.isSuccess) {
      return ApiResponse.failure(
        response.message ?? 'Failed to load chat history.',
        statusCode: response.statusCode,
        errors: response.errors,
      );
    }

    final json = response.data;
    if (json is Map) {
      final map = Map<String, dynamic>.from(json);
      if (map['success'] == false) {
        return ApiResponse.failure(
          map['message']?.toString() ??
              map['error']?.toString() ??
              'Failed to load chat history.',
          statusCode: response.statusCode,
          errors: map['errors'] ?? map['error'],
        );
      }

      final dataField = map['data'];
      if (dataField is Map) {
        return ApiResponse.success(
          RideChatHistoryResponse.fromJson(Map<String, dynamic>.from(dataField)),
          statusCode: response.statusCode,
          message: response.message,
        );
      }
      if (dataField is List) {
        return ApiResponse.success(
          RideChatHistoryResponse.fromJson({
            ...map,
            'rideId': map['rideId'] ?? map['ride_id'] ?? rideId,
            'messages': dataField,
          }),
          statusCode: response.statusCode,
          message: response.message,
        );
      }
      return ApiResponse.success(
        RideChatHistoryResponse.fromJson(map),
        statusCode: response.statusCode,
        message: response.message,
      );
    }

    if (json is List) {
      return ApiResponse.success(
        RideChatHistoryResponse.fromJson({
          'rideId': rideId,
          'messages': json,
        }),
        statusCode: response.statusCode,
        message: response.message,
      );
    }

    return ApiResponse.success(
      RideChatHistoryResponse(rideId: rideId),
      statusCode: response.statusCode,
      message: response.message,
    );
  }

  @override
  Future<ApiResponse<ChatMessageModel>> sendMessage(String rideId, String text) async {
    final cleanText = text.trim();
    final response = await apiService.post<dynamic>(
      ApiEndpoints.rideChat(rideId),
      data: {'message': cleanText},
      fromJson: (json) => json,
    );

    if (!response.isSuccess) {
      return ApiResponse.failure(
        response.message ?? 'Failed to send message.',
        statusCode: response.statusCode,
        errors: response.errors,
      );
    }

    final raw = response.data;
    Map<String, dynamic>? msgMap;

    if (raw is Map) {
      final json = Map<String, dynamic>.from(raw);
      if (json['success'] == false) {
        return ApiResponse.failure(
          json['message']?.toString() ??
              json['error']?.toString() ??
              'Failed to send message.',
          statusCode: response.statusCode,
          errors: json['errors'] ?? json['error'],
        );
      }

      final dataField = json['data'];
      if (dataField is Map) {
        final dataMap = Map<String, dynamic>.from(dataField);
        if (dataMap['message'] is Map) {
          msgMap = Map<String, dynamic>.from(dataMap['message'] as Map);
        } else if (dataMap['chatMessage'] is Map) {
          msgMap = Map<String, dynamic>.from(dataMap['chatMessage'] as Map);
        } else if (dataMap['chat'] is Map) {
          msgMap = Map<String, dynamic>.from(dataMap['chat'] as Map);
        } else {
          msgMap = dataMap;
        }
      } else if (json['message'] is Map) {
        msgMap = Map<String, dynamic>.from(json['message'] as Map);
      } else if (json['chatMessage'] is Map) {
        msgMap = Map<String, dynamic>.from(json['chatMessage'] as Map);
      } else if (json.containsKey('id') ||
          json.containsKey('_id') ||
          json.containsKey('sender_role') ||
          json.containsKey('senderRole')) {
        msgMap = json;
      }
    }

    final parsed = msgMap != null
        ? ChatMessageModel.fromJson(msgMap, defaultSenderRole: 'rider')
        : ChatMessageModel(
            id: '',
            rideId: rideId,
            senderId: '',
            senderRole: 'rider',
            senderName: 'Rider',
            message: cleanText,
            createdAt: DateTime.now().toIso8601String(),
          );

    final normalized = parsed.copyWith(
      rideId: parsed.rideId.isNotEmpty ? parsed.rideId : rideId,
      message: parsed.message.trim().isNotEmpty ? parsed.message : cleanText,
      senderRole: parsed.isFromDriver ? 'rider' : parsed.senderRole,
      createdAt: parsed.createdAt ?? DateTime.now().toIso8601String(),
    );

    return ApiResponse.success(
      normalized,
      statusCode: response.statusCode,
      message: response.message,
    );
  }

  @override
  Future<ApiResponse<bool>> markAsRead(String rideId) async {
    return await apiService.post<bool>(
      ApiEndpoints.rideChatRead(rideId),
      fromJson: (json) {
        if (json is Map<String, dynamic>) {
          return json['success'] == true;
        }
        return true;
      },
    );
  }
}
