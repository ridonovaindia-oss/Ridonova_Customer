import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class NotificationModel {
  final String id;
  final String title;
  final String message;
  final String category; // 'ride', 'promo', 'system'
  final bool isRead;
  final DateTime? createdAt;
  final Map<String, dynamic>? dataPayload;

  const NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    this.category = 'system',
    this.isRead = false,
    this.createdAt,
    this.dataPayload,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    DateTime? parsedDate;
    if (json['createdAt'] != null) {
      parsedDate = DateTime.tryParse(json['createdAt'].toString());
    }

    return NotificationModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Notification',
      message: json['message']?.toString() ?? json['body']?.toString() ?? '',
      category: (json['category']?.toString() ?? 'system').toLowerCase(),
      isRead: json['isRead'] == true || json['read'] == true,
      createdAt: parsedDate,
      dataPayload: json['dataPayload'] is Map<String, dynamic>
          ? json['dataPayload'] as Map<String, dynamic>
          : (json['data'] is Map<String, dynamic> ? json['data'] as Map<String, dynamic> : null),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'category': category,
      'isRead': isRead,
      'createdAt': createdAt?.toIso8601String(),
      'dataPayload': dataPayload,
    };
  }

  NotificationModel copyWith({
    String? id,
    String? title,
    String? message,
    String? category,
    bool? isRead,
    DateTime? createdAt,
    Map<String, dynamic>? dataPayload,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      category: category ?? this.category,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      dataPayload: dataPayload ?? this.dataPayload,
    );
  }

  /// Relative friendly time string (e.g. "10 mins ago", "2 hours ago", "Yesterday")
  String get timeAgo {
    if (createdAt == null) return '';
    final now = DateTime.now();
    final difference = now.difference(createdAt!);

    if (difference.isNegative || difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} mins ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      final day = createdAt!.day.toString().padLeft(2, '0');
      final month = _monthName(createdAt!.month);
      return '$day $month';
    }
  }

  static String _monthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    if (month >= 1 && month <= 12) return months[month - 1];
    return '';
  }

  /// Category-specific icon
  IconData get icon {
    switch (category) {
      case 'ride':
        return Icons.check_circle_outline;
      case 'promo':
        return Icons.card_giftcard;
      case 'system':
      case 'safety':
        return Icons.shield_outlined;
      default:
        return Icons.notifications_none;
    }
  }

  /// Category-specific accent color
  Color get iconColor {
    switch (category) {
      case 'ride':
        return Colors.green;
      case 'promo':
        return AppColors.primary;
      case 'system':
      case 'safety':
        return AppColors.secondary;
      default:
        return AppColors.primary;
    }
  }
}

class NotificationListResponse {
  final int unreadCount;
  final int totalCount;
  final List<NotificationModel> notifications;

  const NotificationListResponse({this.unreadCount = 0, this.totalCount = 0, this.notifications = const []});

  factory NotificationListResponse.fromJson(dynamic json) {
    if (json is Map<String, dynamic>) {
      // Handles both direct data payload or wrapped under 'data'
      Map<String, dynamic> data = json;
      if (json['data'] is Map<String, dynamic>) {
        data = json['data'] as Map<String, dynamic>;
      }

      final unread = (data['unreadCount'] ?? json['unreadCount'] ?? 0) as int;
      final total = (data['totalCount'] ?? json['totalCount'] ?? 0) as int;

      List<NotificationModel> list = [];
      final rawList = data['notifications'] ?? json['notifications'] ?? json['data'];
      if (rawList is List) {
        list = rawList.whereType<Map<String, dynamic>>().map((item) => NotificationModel.fromJson(item)).toList();
      }

      return NotificationListResponse(unreadCount: unread, totalCount: total > 0 ? total : list.length, notifications: list);
    } else if (json is List) {
      final list = json.whereType<Map<String, dynamic>>().map((item) => NotificationModel.fromJson(item)).toList();
      return NotificationListResponse(unreadCount: list.where((n) => !n.isRead).length, totalCount: list.length, notifications: list);
    }

    return const NotificationListResponse();
  }
}
