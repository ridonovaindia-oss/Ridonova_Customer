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

    return FavoriteDriverModel(
      id: idVal,
      favoriteId: json['favoriteId']?.toString() ?? idVal,
      driverId: driverIdVal,
      fullName: json['fullName']?.toString() ?? json['name']?.toString() ?? 'Captain',
      phone: json['phone']?.toString() ?? '',
      profilePhotoUrl: json['profilePhotoUrl']?.toString() ?? json['photo']?.toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 4.9,
      totalRides: (json['totalRides'] ?? json['ridesCount'] as num?)?.toInt() ?? 0,
      vehicleType: json['vehicleType']?.toString() ?? json['vehicle_type']?.toString() ?? 'Sedan',
      vehicleModel: json['vehicleModel']?.toString() ?? json['vehicle_model']?.toString() ?? '',
      vehicleNumber: json['vehicleNumber']?.toString() ?? json['vehicle_number']?.toString() ?? '',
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
