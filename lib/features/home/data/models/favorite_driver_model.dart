class FavoriteDriverModel {
  final String id;
  final String favoriteId;
  final String driverId;
  final String fullName;
  final String phone;
  final String? profilePhotoUrl;
  final double rating;
  final int totalRides;
  final String vehicleType;
  final String vehicleModel;
  final String vehicleNumber;
  final bool isOnline;
  final bool isAvailable;
  final String status;
  final String statusText;
  final bool canRequestDirectly;
  final String? addedAt;

  FavoriteDriverModel({
    required this.id,
    required this.favoriteId,
    required this.driverId,
    required this.fullName,
    required this.phone,
    this.profilePhotoUrl,
    required this.rating,
    required this.totalRides,
    required this.vehicleType,
    required this.vehicleModel,
    required this.vehicleNumber,
    required this.isOnline,
    required this.isAvailable,
    required this.status,
    required this.statusText,
    required this.canRequestDirectly,
    this.addedAt,
  });

  factory FavoriteDriverModel.fromJson(Map<String, dynamic> json) {
    final driverIdVal = json['driverId']?.toString() ?? json['driver_id']?.toString() ?? json['id']?.toString() ?? '';
    final idVal = json['id']?.toString() ?? json['favoriteId']?.toString() ?? driverIdVal;

    double parseRating(dynamic raw) {
      if (raw is num) return raw.toDouble();
      if (raw is String) {
        final parsed = double.tryParse(raw.trim());
        if (parsed != null) return parsed;
      }
      return 5.0;
    }

    int parseInt(dynamic raw) {
      if (raw is num) return raw.toInt();
      if (raw is String) return int.tryParse(raw.trim()) ?? 0;
      return 0;
    }

    final rawPhoto = (json['profilePhotoUrl'] ??
            json['profile_photo_url'] ??
            json['profilePhoto'] ??
            json['photo'] ??
            json['avatar'])
        ?.toString()
        .trim();

    final rawVehicleType = (json['vehicleType'] ??
            json['vehicle_type'] ??
            json['vehicleCategory'] ??
            '')
        .toString()
        .replaceAll(RegExp(r'\s*\(App Legacy\)\s*', caseSensitive: false), '')
        .trim();

    final rawVehicleModel = (json['vehicleModel'] ?? json['vehicle_model'] ?? '').toString().trim();
    final rawVehicleNumber = (json['vehicleNumber'] ??
            json['vehicle_number'] ??
            json['registrationNumber'] ??
            json['registration_number'] ??
            '')
        .toString()
        .trim();

    final ratingVal = parseRating(json['rating'] ?? json['averageRating'] ?? json['average_rating']);

    return FavoriteDriverModel(
      id: idVal,
      favoriteId: json['favoriteId']?.toString() ?? idVal,
      driverId: driverIdVal,
      fullName: (json['fullName'] ?? json['full_name'] ?? json['name'] ?? 'Captain').toString(),
      phone: json['phone']?.toString() ?? '',
      profilePhotoUrl: (rawPhoto != null && rawPhoto.isNotEmpty) ? rawPhoto : null,
      rating: ratingVal > 0 ? ratingVal : 5.0,
      totalRides: parseInt(json['totalRides'] ?? json['total_rides'] ?? json['ridesCount']),
      vehicleType: rawVehicleType,
      vehicleModel: rawVehicleModel,
      vehicleNumber: rawVehicleNumber,
      isOnline: json['isOnline'] == true || json['status'] == 'online',
      isAvailable: json['isAvailable'] == true || json['canRequestDirectly'] == true,
      status: json['status']?.toString() ?? 'offline',
      statusText: json['statusText']?.toString() ??
          (json['isAvailable'] == true ? 'Available Now' : (json['isOnline'] == true ? 'On Another Ride' : 'Offline')),
      canRequestDirectly: json['canRequestDirectly'] == true || json['isAvailable'] == true,
      addedAt: json['addedAt']?.toString() ?? json['created_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'favoriteId': favoriteId,
        'driverId': driverId,
        'fullName': fullName,
        'phone': phone,
        'profilePhotoUrl': profilePhotoUrl,
        'rating': rating,
        'totalRides': totalRides,
        'vehicleType': vehicleType,
        'vehicleModel': vehicleModel,
        'vehicleNumber': vehicleNumber,
        'isOnline': isOnline,
        'isAvailable': isAvailable,
        'status': status,
        'statusText': statusText,
        'canRequestDirectly': canRequestDirectly,
        'addedAt': addedAt,
      };
}

class FavoriteDriversListResponse {
  final int total;
  final int totalFavorites;
  final int availableCount;
  final List<FavoriteDriverModel> favorites;

  FavoriteDriversListResponse({
    required this.total,
    required this.totalFavorites,
    required this.availableCount,
    required this.favorites,
  });

  factory FavoriteDriversListResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic> ? json['data'] as Map<String, dynamic> : json;
    final rawList = data['favorites'] ?? (json['favorites'] ?? (json is List ? json : []));
    final List list = rawList is List ? rawList : [];

    final favs = list.map((e) => FavoriteDriverModel.fromJson(e as Map<String, dynamic>)).toList();
    final avail = favs.where((f) => f.isAvailable).length;

    return FavoriteDriversListResponse(
      total: (data['total'] as num?)?.toInt() ?? favs.length,
      totalFavorites: (data['totalFavorites'] as num?)?.toInt() ?? favs.length,
      availableCount: (data['availableCount'] as num?)?.toInt() ?? avail,
      favorites: favs,
    );
  }
}

class DriverAvailabilityModel {
  final String driverId;
  final String driverName;
  final bool isOnline;
  final bool isAvailable;
  final String status;
  final bool canRequestDirectly;
  final String message;

  DriverAvailabilityModel({
    required this.driverId,
    required this.driverName,
    required this.isOnline,
    required this.isAvailable,
    required this.status,
    required this.canRequestDirectly,
    required this.message,
  });

  factory DriverAvailabilityModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic> ? json['data'] as Map<String, dynamic> : json;
    return DriverAvailabilityModel(
      driverId: data['driverId']?.toString() ?? '',
      driverName: data['driverName']?.toString() ?? 'Driver',
      isOnline: data['isOnline'] == true,
      isAvailable: data['isAvailable'] == true,
      status: data['status']?.toString() ?? 'offline',
      canRequestDirectly: data['canRequestDirectly'] == true || data['isAvailable'] == true,
      message: data['message']?.toString() ?? '',
    );
  }
}
