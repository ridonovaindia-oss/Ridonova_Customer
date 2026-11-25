/// Data model representing an individual in-ride chat message
class ChatMessageModel {
  final String id;
  final String rideId;
  final String senderId;
  final String senderRole; // 'rider' | 'driver'
  final String senderName;
  final String message;
  final bool isRead;
  final String? createdAt;

  const ChatMessageModel({
    required this.id,
    required this.rideId,
    required this.senderId,
    required this.senderRole,
    required this.senderName,
    required this.message,
    this.isRead = false,
    this.createdAt,
  });

  bool get isFromDriver {
    final role = senderRole.trim().toLowerCase();
    return role == 'driver' || role == 'captain';
  }

  bool get isFromRider {
    final role = senderRole.trim().toLowerCase();
    return role == 'rider' ||
        role == 'customer' ||
        role == 'user' ||
        role == 'passenger';
  }

  factory ChatMessageModel.fromJson(
    Map<String, dynamic> json, {
    String defaultSenderRole = 'driver',
  }) {
    final senderMap = json['sender'] is Map
        ? Map<String, dynamic>.from(json['sender'] as Map)
        : null;

    final rawMessage =
        json['message'] ?? json['message_text'] ?? json['messageText'] ?? json['text'] ?? json['content'] ?? json['body'];
    final messageText = rawMessage is String ? rawMessage : '';

    final rawRole =
        json['sender_role'] ??
        json['senderRole'] ??
        json['role'] ??
        senderMap?['role'];
    final resolvedRole =
        (rawRole != null && rawRole.toString().trim().isNotEmpty)
            ? rawRole.toString().trim()
            : defaultSenderRole;

    return ChatMessageModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      rideId: json['ride_id']?.toString() ?? json['rideId']?.toString() ?? '',
      senderId: json['sender_id']?.toString() ??
          json['senderId']?.toString() ??
          json['userId']?.toString() ??
          senderMap?['id']?.toString() ??
          senderMap?['_id']?.toString() ??
          '',
      senderRole: resolvedRole,
      senderName: json['sender_name']?.toString() ??
          json['senderName']?.toString() ??
          senderMap?['name']?.toString() ??
          senderMap?['fullName']?.toString() ??
          '',
      message: messageText,
      isRead: json['is_read'] == true || json['isRead'] == true,
      createdAt:
          json['created_at']?.toString() ?? json['createdAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'ride_id': rideId,
    'sender_id': senderId,
    'sender_role': senderRole,
    'sender_name': senderName,
    'message': message,
    'is_read': isRead,
    if (createdAt != null) 'created_at': createdAt,
  };

  ChatMessageModel copyWith({
    String? id,
    String? rideId,
    String? senderId,
    String? senderRole,
    String? senderName,
    String? message,
    bool? isRead,
    String? createdAt,
  }) {
    return ChatMessageModel(
      id: id ?? this.id,
      rideId: rideId ?? this.rideId,
      senderId: senderId ?? this.senderId,
      senderRole: senderRole ?? this.senderRole,
      senderName: senderName ?? this.senderName,
      message: message ?? this.message,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Model representing chat history response returned by GET /api/rides/:id/chat
class RideChatHistoryResponse {
  final String rideId;
  final String status;
  final bool canChat;
  final String role;
  final List<String> quickReplies;
  final List<ChatMessageModel> messages;

  const RideChatHistoryResponse({
    required this.rideId,
    this.status = '',
    this.canChat = true,
    this.role = 'rider',
    this.quickReplies = const [],
    this.messages = const [],
  });

  factory RideChatHistoryResponse.fromJson(Map<String, dynamic> json) {
    final rawMessages = json['messages'] is List
        ? json['messages'] as List
        : (json['chats'] is List ? json['chats'] as List : const []);
    final rawQuickReplies = json['quickReplies'] is List
        ? json['quickReplies'] as List
        : (json['quick_replies'] is List
            ? json['quick_replies'] as List
            : const []);
    final canChatRaw =
        json.containsKey('canChat') ? json['canChat'] : json['can_chat'];

    return RideChatHistoryResponse(
      rideId: json['rideId']?.toString() ?? json['ride_id']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      canChat: canChatRaw != false,
      role: json['role']?.toString() ?? 'rider',
      quickReplies: rawQuickReplies.map((e) => e.toString()).toList(),
      messages: rawMessages
          .whereType<Map>()
          .map((m) => ChatMessageModel.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'rideId': rideId,
    'status': status,
    'canChat': canChat,
    'role': role,
    'quickReplies': quickReplies,
    'messages': messages.map((m) => m.toJson()).toList(),
  };

  RideChatHistoryResponse copyWith({
    String? rideId,
    String? status,
    bool? canChat,
    String? role,
    List<String>? quickReplies,
    List<ChatMessageModel>? messages,
  }) {
    return RideChatHistoryResponse(
      rideId: rideId ?? this.rideId,
      status: status ?? this.status,
      canChat: canChat ?? this.canChat,
      role: role ?? this.role,
      quickReplies: quickReplies ?? this.quickReplies,
      messages: messages ?? this.messages,
    );
  }
}
