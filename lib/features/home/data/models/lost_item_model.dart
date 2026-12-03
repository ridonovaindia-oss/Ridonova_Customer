import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

enum LostItemCategory {
  phone,
  wallet,
  keys,
  bag,
  electronics,
  clothing,
  documents,
  other;

  String get apiValue {
    switch (this) {
      case LostItemCategory.phone:
        return 'phone';
      case LostItemCategory.wallet:
        return 'wallet';
      case LostItemCategory.keys:
        return 'keys';
      case LostItemCategory.bag:
        return 'bag';
      case LostItemCategory.electronics:
        return 'electronics';
      case LostItemCategory.clothing:
        return 'clothing';
      case LostItemCategory.documents:
        return 'documents';
      case LostItemCategory.other:
        return 'other';
    }
  }

  String get label {
    switch (this) {
      case LostItemCategory.phone:
        return 'Mobile / Phone';
      case LostItemCategory.wallet:
        return 'Wallet / Purse';
      case LostItemCategory.keys:
        return 'Keys';
      case LostItemCategory.bag:
        return 'Bag / Backpack';
      case LostItemCategory.electronics:
        return 'Electronics';
      case LostItemCategory.clothing:
        return 'Clothing';
      case LostItemCategory.documents:
        return 'Documents / ID';
      case LostItemCategory.other:
        return 'Other Item';
    }
  }

  String get emoji {
    switch (this) {
      case LostItemCategory.phone:
        return '📱';
      case LostItemCategory.wallet:
        return '👛';
      case LostItemCategory.keys:
        return '🔑';
      case LostItemCategory.bag:
        return '🎒';
      case LostItemCategory.electronics:
        return '💻';
      case LostItemCategory.clothing:
        return '🧥';
      case LostItemCategory.documents:
        return '📄';
      case LostItemCategory.other:
        return '📦';
    }
  }

  static LostItemCategory fromString(String? val) {
    if (val == null) return LostItemCategory.other;
    final lower = val.toLowerCase().trim();
    for (final cat in LostItemCategory.values) {
      if (cat.apiValue == lower || cat.name == lower) {
        return cat;
      }
    }
    if (lower.contains('phone') || lower.contains('mobile')) return LostItemCategory.phone;
    if (lower.contains('wallet') || lower.contains('purse')) return LostItemCategory.wallet;
    if (lower.contains('key')) return LostItemCategory.keys;
    if (lower.contains('bag') || lower.contains('pack')) return LostItemCategory.bag;
    if (lower.contains('laptop') || lower.contains('electronic') || lower.contains('earbud')) return LostItemCategory.electronics;
    if (lower.contains('cloth') || lower.contains('jacket')) return LostItemCategory.clothing;
    if (lower.contains('doc') || lower.contains('card') || lower.contains('passport')) return LostItemCategory.documents;
    return LostItemCategory.other;
  }
}

enum LostItemStatus {
  reported,
  driverFound,
  driverNotFound,
  returned,
  closed;

  String get apiValue {
    switch (this) {
      case LostItemStatus.reported:
        return 'reported';
      case LostItemStatus.driverFound:
        return 'driver_found';
      case LostItemStatus.driverNotFound:
        return 'driver_not_found';
      case LostItemStatus.returned:
        return 'returned';
      case LostItemStatus.closed:
        return 'closed';
    }
  }

  String get label {
    switch (this) {
      case LostItemStatus.reported:
        return 'Reported';
      case LostItemStatus.driverFound:
        return 'Found by Captain';
      case LostItemStatus.driverNotFound:
        return 'Not Found';
      case LostItemStatus.returned:
        return 'Returned';
      case LostItemStatus.closed:
        return 'Closed';
    }
  }

  Color get color {
    switch (this) {
      case LostItemStatus.reported:
        return Colors.orange.shade700;
      case LostItemStatus.driverFound:
        return const Color(0xFF16A34A); // Green
      case LostItemStatus.driverNotFound:
        return AppColors.error;
      case LostItemStatus.returned:
        return Colors.teal;
      case LostItemStatus.closed:
        return Colors.grey.shade600;
    }
  }

  Color get backgroundColor {
    switch (this) {
      case LostItemStatus.reported:
        return Colors.orange.shade50;
      case LostItemStatus.driverFound:
        return const Color(0xFFDCFCE7);
      case LostItemStatus.driverNotFound:
        return Colors.red.shade50;
      case LostItemStatus.returned:
        return Colors.teal.shade50;
      case LostItemStatus.closed:
        return Colors.grey.shade100;
    }
  }

  int get stepIndex {
    switch (this) {
      case LostItemStatus.reported:
        return 1;
      case LostItemStatus.driverFound:
      case LostItemStatus.driverNotFound:
        return 3;
      case LostItemStatus.returned:
      case LostItemStatus.closed:
        return 4;
    }
  }

  static LostItemStatus fromString(String? val) {
    if (val == null) return LostItemStatus.reported;
    final lower = val.toLowerCase().trim();
    if (lower == 'driver_found' || lower == 'driverfound' || lower == 'found') {
      return LostItemStatus.driverFound;
    }
    if (lower == 'driver_not_found' || lower == 'drivernotfound' || lower == 'not_found' || lower == 'notfound') {
      return LostItemStatus.driverNotFound;
    }
    if (lower == 'returned') {
      return LostItemStatus.returned;
    }
    if (lower == 'closed') {
      return LostItemStatus.closed;
    }
    return LostItemStatus.reported;
  }
}

class LostItemModel {
  final String id;
  final String rideId;
  final String? riderId;
  final String? driverId;
  final String? driverName;
  final String? driverPhone;
  final String? vehiclePlate;
  final LostItemCategory category;
  final String description;
  final String? contactPhone;
  final LostItemStatus status;
  final bool driverFound;
  final String? driverNote;
  final String? driverRespondedAt;
  final String? adminNote;
  final String? pickupAddress;
  final String? dropoffAddress;
  final String? reportedAt;
  final String? updatedAt;

  const LostItemModel({
    required this.id,
    required this.rideId,
    this.riderId,
    this.driverId,
    this.driverName,
    this.driverPhone,
    this.vehiclePlate,
    this.category = LostItemCategory.other,
    required this.description,
    this.contactPhone,
    this.status = LostItemStatus.reported,
    this.driverFound = false,
    this.driverNote,
    this.driverRespondedAt,
    this.adminNote,
    this.pickupAddress,
    this.dropoffAddress,
    this.reportedAt,
    this.updatedAt,
  });

  bool get isReported => status == LostItemStatus.reported;
  bool get isDriverFound => status == LostItemStatus.driverFound || driverFound == true;
  bool get isHandoverPending => status == LostItemStatus.driverFound;
  bool get isDriverNotFound => status == LostItemStatus.driverNotFound;
  bool get isReturned => status == LostItemStatus.returned;
  bool get isClosed => status == LostItemStatus.closed;

  factory LostItemModel.fromJson(Map<String, dynamic> json) {
    final driverObj = json['driver'] is Map<String, dynamic>
        ? json['driver'] as Map<String, dynamic>
        : (json['captain'] is Map<String, dynamic> ? json['captain'] as Map<String, dynamic> : null);

    final parsedCategory = LostItemCategory.fromString(json['category']?.toString());
    final rawStatus = json['status']?.toString();
    final driverFoundBool = json['driverFound'] == true ||
        json['found'] == true ||
        rawStatus == 'driver_found';

    return LostItemModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      rideId: json['rideId']?.toString() ?? json['tripId']?.toString() ?? '',
      riderId: json['riderId']?.toString() ?? json['userId']?.toString(),
      driverId: json['driverId']?.toString() ?? driverObj?['id']?.toString() ?? driverObj?['_id']?.toString(),
      driverName: json['driverName']?.toString() ?? driverObj?['name']?.toString() ?? driverObj?['fullName']?.toString(),
      driverPhone: json['driverPhone']?.toString() ?? driverObj?['phone']?.toString(),
      vehiclePlate: json['vehiclePlate']?.toString() ??
          json['vehicleNumber']?.toString() ??
          driverObj?['vehiclePlate']?.toString() ??
          driverObj?['vehicleNumber']?.toString(),
      category: parsedCategory,
      description: json['description']?.toString() ?? '',
      contactPhone: json['contactPhone']?.toString() ?? json['phone']?.toString(),
      status: LostItemStatus.fromString(rawStatus),
      driverFound: driverFoundBool,
      driverNote: json['driverNote']?.toString() ?? json['note']?.toString(),
      driverRespondedAt: json['driverRespondedAt']?.toString(),
      adminNote: json['adminNote']?.toString(),
      pickupAddress: json['pickupAddress']?.toString() ?? json['pickup']?.toString(),
      dropoffAddress: json['dropoffAddress']?.toString() ?? json['drop']?.toString() ?? json['dropAddress']?.toString(),
      reportedAt: json['reportedAt']?.toString() ?? json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'rideId': rideId,
    if (riderId != null) 'riderId': riderId,
    if (driverId != null) 'driverId': driverId,
    if (driverName != null) 'driverName': driverName,
    if (driverPhone != null) 'driverPhone': driverPhone,
    if (vehiclePlate != null) 'vehiclePlate': vehiclePlate,
    'category': category.apiValue,
    'description': description,
    if (contactPhone != null) 'contactPhone': contactPhone,
    'status': status.apiValue,
    'driverFound': driverFound,
    if (driverNote != null) 'driverNote': driverNote,
    if (driverRespondedAt != null) 'driverRespondedAt': driverRespondedAt,
    if (adminNote != null) 'adminNote': adminNote,
    if (pickupAddress != null) 'pickupAddress': pickupAddress,
    if (dropoffAddress != null) 'dropoffAddress': dropoffAddress,
    if (reportedAt != null) 'reportedAt': reportedAt,
    if (updatedAt != null) 'updatedAt': updatedAt,
  };

  LostItemModel copyWith({
    String? id,
    String? rideId,
    String? riderId,
    String? driverId,
    String? driverName,
    String? driverPhone,
    String? vehiclePlate,
    LostItemCategory? category,
    String? description,
    String? contactPhone,
    LostItemStatus? status,
    bool? driverFound,
    String? driverNote,
    String? driverRespondedAt,
    String? adminNote,
    String? pickupAddress,
    String? dropoffAddress,
    String? reportedAt,
    String? updatedAt,
  }) {
    return LostItemModel(
      id: id ?? this.id,
      rideId: rideId ?? this.rideId,
      riderId: riderId ?? this.riderId,
      driverId: driverId ?? this.driverId,
      driverName: driverName ?? this.driverName,
      driverPhone: driverPhone ?? this.driverPhone,
      vehiclePlate: vehiclePlate ?? this.vehiclePlate,
      category: category ?? this.category,
      description: description ?? this.description,
      contactPhone: contactPhone ?? this.contactPhone,
      status: status ?? this.status,
      driverFound: driverFound ?? this.driverFound,
      driverNote: driverNote ?? this.driverNote,
      driverRespondedAt: driverRespondedAt ?? this.driverRespondedAt,
      adminNote: adminNote ?? this.adminNote,
      pickupAddress: pickupAddress ?? this.pickupAddress,
      dropoffAddress: dropoffAddress ?? this.dropoffAddress,
      reportedAt: reportedAt ?? this.reportedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
