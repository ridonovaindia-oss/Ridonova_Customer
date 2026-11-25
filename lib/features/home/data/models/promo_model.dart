class PromoItemModel {
  final String id;
  final String code;
  final String title;
  final String description;
  final String discountType;
  final double discountValue;
  final String formattedDiscount;
  final double maxDiscountCap;
  final double minFare;
  final String formattedMinFare;
  final List<String> vehicleTypes;
  final String? expiryDateFormatted;
  final List<String> terms;
  final bool isApplicable;
  final String? reasonNotApplicable;
  final double estimatedDiscount;
  final double finalFare;

  PromoItemModel({
    required this.id,
    required this.code,
    required this.title,
    required this.description,
    required this.discountType,
    required this.discountValue,
    required this.formattedDiscount,
    required this.maxDiscountCap,
    required this.minFare,
    required this.formattedMinFare,
    required this.vehicleTypes,
    this.expiryDateFormatted,
    required this.terms,
    required this.isApplicable,
    this.reasonNotApplicable,
    required this.estimatedDiscount,
    required this.finalFare,
  });

  factory PromoItemModel.fromJson(Map<String, dynamic> json) {
    final termsList = json['terms'] is List ? json['terms'] as List : [];
    final vTypes = json['vehicleTypes'] is List ? json['vehicleTypes'] as List : [];

    return PromoItemModel(
      id: json['id']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      title: json['title']?.toString() ?? json['code']?.toString() ?? 'Promo',
      description: json['description']?.toString() ?? '',
      discountType: json['discountType']?.toString() ?? 'Fixed',
      discountValue: (json['discountValue'] as num?)?.toDouble() ?? 0.0,
      formattedDiscount: json['formattedDiscount']?.toString() ?? 'Discount',
      maxDiscountCap: (json['maxDiscountCap'] as num?)?.toDouble() ?? 100.0,
      minFare: (json['minFare'] as num?)?.toDouble() ?? 0.0,
      formattedMinFare: json['formattedMinFare']?.toString() ?? '₹ 0',
      vehicleTypes: vTypes.map((e) => e.toString()).toList(),
      expiryDateFormatted: json['expiryDateFormatted']?.toString(),
      terms: termsList.map((e) => e.toString()).toList(),
      isApplicable: json['isApplicable'] == true,
      reasonNotApplicable: json['reasonNotApplicable']?.toString(),
      estimatedDiscount: (json['estimatedDiscount'] as num?)?.toDouble() ?? 0.0,
      finalFare: (json['finalFare'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class PromoCatalogResponse {
  final int total;
  final List<PromoItemModel> promos;

  PromoCatalogResponse({required this.total, required this.promos});

  factory PromoCatalogResponse.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> data = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;

    final List list = data['promos'] is List ? data['promos'] as List : (data is List ? data as List : []);

    final promos = list
        .where((e) => e != null && e is Map)
        .map((e) => PromoItemModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    return PromoCatalogResponse(
      total: (data['total'] as num?)?.toInt() ?? promos.length,
      promos: promos,
    );
  }
}

class PromoValidateResponse {
  final String code;
  final double fareAmount;
  final double discountApplied;
  final double netPayable;
  final String discountType;
  final String message;

  PromoValidateResponse({
    required this.code,
    required this.fareAmount,
    required this.discountApplied,
    required this.netPayable,
    required this.discountType,
    required this.message,
  });

  factory PromoValidateResponse.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> data = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;

    return PromoValidateResponse(
      code: data['code']?.toString() ?? '',
      fareAmount: (data['fareAmount'] ?? data['fare'] as num?)?.toDouble() ?? 0.0,
      discountApplied: (data['discountApplied'] ?? data['discount'] as num?)?.toDouble() ?? 0.0,
      netPayable: (data['netPayable'] as num?)?.toDouble() ?? 0.0,
      discountType: data['discountType']?.toString() ?? 'Fixed',
      message: data['message']?.toString() ?? json['message']?.toString() ?? 'Promo code applied successfully!',
    );
  }
}
