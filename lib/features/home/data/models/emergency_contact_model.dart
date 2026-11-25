/// Model representing an Emergency Contact (Max 5 allowed per rider)
class EmergencyContactModel {
  final String id;
  final String name;
  final String phone;
  final String formattedPhone;
  final String relation;
  final bool shareRideAutomatically;
  final String? createdAt;

  const EmergencyContactModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.formattedPhone,
    this.relation = 'Other',
    this.shareRideAutomatically = false,
    this.createdAt,
  });

  factory EmergencyContactModel.fromJson(Map<String, dynamic> json) {
    final rawPhone = json['phone']?.toString() ?? '';
    final formatted = json['formattedPhone']?.toString() ??
        (rawPhone.length == 10
            ? '+91 ${rawPhone.substring(0, 5)} ${rawPhone.substring(5)}'
            : rawPhone);

    return EmergencyContactModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      phone: rawPhone,
      formattedPhone: formatted,
      relation: json['relation']?.toString() ?? 'Other',
      shareRideAutomatically: json['shareRideAutomatically'] == true,
      createdAt: json['createdAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      'name': name,
      'phone': phone,
      'relation': relation,
      'shareRideAutomatically': shareRideAutomatically,
    };
  }

  EmergencyContactModel copyWith({
    String? id,
    String? name,
    String? phone,
    String? formattedPhone,
    String? relation,
    bool? shareRideAutomatically,
    String? createdAt,
  }) {
    return EmergencyContactModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      formattedPhone: formattedPhone ?? this.formattedPhone,
      relation: relation ?? this.relation,
      shareRideAutomatically:
          shareRideAutomatically ?? this.shareRideAutomatically,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Response payload from GET /api/rider/emergency-contacts
class EmergencyContactsResponseModel {
  final List<EmergencyContactModel> contacts;
  final int total;
  final int maxAllowed;

  const EmergencyContactsResponseModel({
    required this.contacts,
    required this.total,
    this.maxAllowed = 5,
  });

  factory EmergencyContactsResponseModel.fromJson(Map<String, dynamic> json) {
    // Check if nested in 'data'
    final root = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;

    final rawList = root['contacts'] ?? root['emergencyContacts'] ?? json['contacts'] ?? [];
    final List<EmergencyContactModel> parsedContacts = [];
    if (rawList is List) {
      for (final item in rawList) {
        if (item is Map<String, dynamic>) {
          parsedContacts.add(EmergencyContactModel.fromJson(item));
        }
      }
    }

    final total = (root['total'] as num?)?.toInt() ?? parsedContacts.length;
    final maxAllowed = (root['maxAllowed'] as num?)?.toInt() ?? 5;

    return EmergencyContactsResponseModel(
      contacts: parsedContacts,
      total: total,
      maxAllowed: maxAllowed,
    );
  }
}

/// Response payload from POST /api/rider/rides/:rideId/sos
class SosAlertResponseModel {
  final String alertId;
  final int contactsNotified;
  final String emergencyNumber;
  final String status;
  final String? trackingUrl;
  final String? message;

  const SosAlertResponseModel({
    required this.alertId,
    required this.contactsNotified,
    this.emergencyNumber = '112',
    this.status = 'active',
    this.trackingUrl,
    this.message,
  });

  factory SosAlertResponseModel.fromJson(Map<String, dynamic> json) {
    final root = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;

    return SosAlertResponseModel(
      alertId: root['alertId']?.toString() ?? root['id']?.toString() ?? 'SOS-ACTIVE',
      contactsNotified: (root['contactsNotified'] as num?)?.toInt() ?? 0,
      emergencyNumber: root['emergencyNumber']?.toString() ?? '112',
      status: root['status']?.toString() ?? 'active',
      trackingUrl: root['trackingUrl']?.toString() ?? root['publicTrackingUrl']?.toString(),
      message: json['message']?.toString() ?? root['message']?.toString(),
    );
  }
}

