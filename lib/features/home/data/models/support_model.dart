class SupportCategoryModel {
  final String id;
  final String name;
  final String nameHi;
  final String description;
  final String icon;
  final bool requiresRideId;
  final String priority;

  SupportCategoryModel({
    required this.id,
    required this.name,
    required this.nameHi,
    required this.description,
    required this.icon,
    required this.requiresRideId,
    required this.priority,
  });

  factory SupportCategoryModel.fromJson(Map<String, dynamic> json) {
    return SupportCategoryModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? json['title']?.toString() ?? '',
      nameHi: json['nameHi']?.toString() ?? json['name_hi']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      icon: json['icon']?.toString() ?? 'help_outline',
      requiresRideId: json['requiresRideId'] == true || json['requires_ride_id'] == true,
      priority: json['priority']?.toString() ?? 'medium',
    );
  }
}

class SupportFaqModel {
  final String id;
  final String question;
  final String answer;

  SupportFaqModel({required this.id, required this.question, required this.answer});

  factory SupportFaqModel.fromJson(Map<String, dynamic> json) {
    return SupportFaqModel(
      id: json['id']?.toString() ?? '',
      question: json['question']?.toString() ?? '',
      answer: json['answer']?.toString() ?? '',
    );
  }
}

class SupportCategoriesResponse {
  final int totalCategories;
  final List<SupportCategoryModel> categories;
  final List<SupportFaqModel> faqs;

  SupportCategoriesResponse({required this.totalCategories, required this.categories, required this.faqs});

  factory SupportCategoriesResponse.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> data =
        json['data'] is Map ? Map<String, dynamic>.from(json['data'] as Map) : json;

    final catsList = data['categories'] is List ? data['categories'] as List : [];
    final faqsList = data['faqs'] is List ? data['faqs'] as List : [];

    return SupportCategoriesResponse(
      totalCategories: (data['totalCategories'] as num?)?.toInt() ?? catsList.length,
      categories: catsList
          .where((e) => e != null && e is Map)
          .map((e) => SupportCategoryModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      faqs: faqsList.where((e) => e != null && e is Map).map((e) => SupportFaqModel.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
    );
  }
}

class SupportTicketMessageModel {
  final String id;
  final String sender; // 'rider', 'support', 'system', 'agent'
  final String message;
  final String createdAt;

  SupportTicketMessageModel({required this.id, required this.sender, required this.message, required this.createdAt});

  factory SupportTicketMessageModel.fromJson(Map<String, dynamic> json) {
    return SupportTicketMessageModel(
      id: json['id']?.toString() ?? '',
      sender: json['sender']?.toString() ?? json['senderType']?.toString() ?? 'rider',
      message: json['message']?.toString() ?? json['text']?.toString() ?? '',
      createdAt: json['createdAt']?.toString() ?? json['created_at']?.toString() ?? json['date']?.toString() ?? '',
    );
  }
}

class SupportTicketModel {
  final String id;
  final String ticketId;
  final String categoryId;
  final String categoryName;
  final String? rideId;
  final String subject;
  final String description;
  final String status; // 'pending', 'in_progress', 'resolved'
  final String statusText;
  final String priority;
  final String createdAt;
  final String? updatedAt;
  final List<SupportTicketMessageModel> messages;

  SupportTicketModel({
    required this.id,
    required this.ticketId,
    required this.categoryId,
    required this.categoryName,
    this.rideId,
    required this.subject,
    required this.description,
    required this.status,
    required this.statusText,
    required this.priority,
    required this.createdAt,
    this.updatedAt,
    required this.messages,
  });

  factory SupportTicketModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> map = json;
    if (map['data'] is Map) {
      map = Map<String, dynamic>.from(map['data'] as Map);
    }
    if (map['ticket'] is Map) {
      map = Map<String, dynamic>.from(map['ticket'] as Map);
    }

    final rawId = map['id']?.toString() ?? map['ticketId']?.toString() ?? map['ticket_id']?.toString() ?? '';
    final msgList = map['messages'] is List ? map['messages'] as List : [];

    final statusVal = map['status']?.toString() ?? 'pending';
    String statusLabel = 'Pending Review';
    if (statusVal == 'in_progress' || statusVal == 'processing') {
      statusLabel = 'In Progress';
    } else if (statusVal == 'resolved' || statusVal == 'closed') {
      statusLabel = 'Resolved';
    }

    return SupportTicketModel(
      id: rawId,
      ticketId: map['ticketId']?.toString() ?? rawId,
      categoryId: map['categoryId']?.toString() ?? map['category_id']?.toString() ?? '',
      categoryName: map['categoryName']?.toString() ?? map['category_name']?.toString() ?? 'General Issue',
      rideId: map['rideId']?.toString() ?? map['ride_id']?.toString(),
      subject: map['subject']?.toString() ?? 'Support Ticket',
      description: map['description']?.toString() ?? '',
      status: statusVal,
      statusText: map['statusText']?.toString() ?? statusLabel,
      priority: map['priority']?.toString() ?? 'normal',
      createdAt: map['createdAt']?.toString() ?? map['created_at']?.toString() ?? '',
      updatedAt: map['updatedAt']?.toString() ?? map['updated_at']?.toString(),
      messages: msgList
          .where((e) => e != null && e is Map)
          .map((e) => SupportTicketMessageModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}

class AiChatResponseModel {
  final String reply;
  final bool escalatedToHuman;
  final String? ticketId;
  final String? agentStatus;
  final List<String> quickSuggestions;

  AiChatResponseModel({required this.reply, required this.escalatedToHuman, this.ticketId, this.agentStatus, required this.quickSuggestions});

  factory AiChatResponseModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> data =
        json['data'] is Map ? Map<String, dynamic>.from(json['data'] as Map) : json;

    final suggestions = data['quickSuggestions'] is List ? data['quickSuggestions'] as List : [];

    return AiChatResponseModel(
      reply: data['reply']?.toString() ?? data['message']?.toString() ?? 'How can I assist you today?',
      escalatedToHuman: data['escalatedToHuman'] == true || data['escalated'] == true,
      ticketId: data['ticketId']?.toString() ?? data['ticket_id']?.toString(),
      agentStatus: data['agentStatus']?.toString() ?? data['agent_status']?.toString(),
      quickSuggestions: suggestions.map((e) => e.toString()).toList(),
    );
  }
}
