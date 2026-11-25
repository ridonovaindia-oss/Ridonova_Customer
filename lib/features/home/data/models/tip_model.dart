/// Model for checking tipping status and constraints for a ride
class RideTipStatusModel {
  final String rideId;
  final bool hasTipped;
  final double tipAmount;
  final String? method;
  final bool canTip;
  final double minAllowed;
  final double maxAllowed;
  final List<double> suggestedAmounts;

  const RideTipStatusModel({
    required this.rideId,
    this.hasTipped = false,
    this.tipAmount = 0.0,
    this.method,
    this.canTip = true,
    this.minAllowed = 10.0,
    this.maxAllowed = 500.0,
    this.suggestedAmounts = const [10.0, 20.0, 50.0, 100.0],
  });

  factory RideTipStatusModel.fromJson(Map<String, dynamic> json, {String? fallbackRideId}) {
    final root = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : (json['tip'] is Map<String, dynamic>
            ? json['tip'] as Map<String, dynamic>
            : json);

    final suggested = (root['suggestedAmounts'] as List?)
            ?.map((e) => (e as num).toDouble())
            .toList() ??
        const [10.0, 20.0, 50.0, 100.0];

    final hasTipped = root['hasTipped'] == true || (root['tipAmount'] as num? ?? 0) > 0;
    final tipAmt = (root['tipAmount'] as num?)?.toDouble() ?? 0.0;

    return RideTipStatusModel(
      rideId: root['rideId']?.toString() ?? fallbackRideId ?? '',
      hasTipped: hasTipped,
      tipAmount: tipAmt,
      method: root['method']?.toString(),
      canTip: root['canTip'] == true || (!hasTipped && tipAmt == 0),
      minAllowed: (root['minAllowed'] as num?)?.toDouble() ?? 10.0,
      maxAllowed: (root['maxAllowed'] as num?)?.toDouble() ?? 500.0,
      suggestedAmounts: suggested,
    );
  }

  Map<String, dynamic> toJson() => {
    'rideId': rideId,
    'hasTipped': hasTipped,
    'tipAmount': tipAmount,
    if (method != null) 'method': method,
    'canTip': canTip,
    'minAllowed': minAllowed,
    'maxAllowed': maxAllowed,
    'suggestedAmounts': suggestedAmounts,
  };
}

/// Result returned when sending or initiating a tip (Wallet instant or Razorpay order)
class SendTipResult {
  final bool isSuccess;
  final bool requiresPayment;
  final String? orderId;
  final double tipAmount;
  final String? currency;
  final String? keyId;
  final String method;
  final double? newWalletBalance;
  final String? driverName;
  final String? paidAt;
  final String? paymentId;
  final String? message;
  final String? errorMessage;
  final bool needsTopUp;
  final double? currentWalletBalance;
  final double? requiredWalletAmount;

  const SendTipResult({
    required this.isSuccess,
    this.requiresPayment = false,
    this.orderId,
    this.tipAmount = 0.0,
    this.currency = 'INR',
    this.keyId,
    this.method = 'wallet',
    this.newWalletBalance,
    this.driverName,
    this.paidAt,
    this.paymentId,
    this.message,
    this.errorMessage,
    this.needsTopUp = false,
    this.currentWalletBalance,
    this.requiredWalletAmount,
  });

  factory SendTipResult.fromJson(Map<String, dynamic> json) {
    final isSuccess = json['success'] == true;
    final requiresPayment = json['requiresPayment'] == true;
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : <String, dynamic>{};
    final errors = json['errors'] is Map<String, dynamic>
        ? json['errors'] as Map<String, dynamic>
        : <String, dynamic>{};

    return SendTipResult(
      isSuccess: isSuccess,
      requiresPayment: requiresPayment,
      orderId: data['orderId']?.toString() ?? data['id']?.toString(),
      tipAmount: (data['tipAmount'] as num?)?.toDouble() ??
          (data['amount'] as num?)?.toDouble() ??
          0.0,
      currency: data['currency']?.toString() ?? 'INR',
      keyId: data['keyId']?.toString(),
      method: data['method']?.toString() ?? (requiresPayment ? 'online' : 'wallet'),
      newWalletBalance: (data['riderWalletBalance'] as num?)?.toDouble(),
      driverName: data['driverName']?.toString() ?? data['captainName']?.toString(),
      paidAt: data['paidAt']?.toString(),
      paymentId: data['paymentId']?.toString(),
      message: json['message']?.toString(),
      errorMessage: !isSuccess ? json['message']?.toString() : null,
      needsTopUp: errors['needsTopUp'] == true,
      currentWalletBalance: (errors['currentBalance'] as num?)?.toDouble(),
      requiredWalletAmount: (errors['requiredAmount'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'isSuccess': isSuccess,
    'requiresPayment': requiresPayment,
    if (orderId != null) 'orderId': orderId,
    'tipAmount': tipAmount,
    'currency': currency,
    if (keyId != null) 'keyId': keyId,
    'method': method,
    if (newWalletBalance != null) 'newWalletBalance': newWalletBalance,
    if (driverName != null) 'driverName': driverName,
    if (paidAt != null) 'paidAt': paidAt,
    if (paymentId != null) 'paymentId': paymentId,
    if (message != null) 'message': message,
    if (errorMessage != null) 'errorMessage': errorMessage,
    'needsTopUp': needsTopUp,
    if (currentWalletBalance != null) 'currentWalletBalance': currentWalletBalance,
    if (requiredWalletAmount != null) 'requiredWalletAmount': requiredWalletAmount,
  };
}

/// Result returned after verifying online tip payment
class VerifyTipResult {
  final bool isSuccess;
  final String? rideId;
  final double tipAmount;
  final String method;
  final String status;
  final String? paymentId;
  final String? message;
  final String? errorMessage;

  const VerifyTipResult({
    required this.isSuccess,
    this.rideId,
    this.tipAmount = 0.0,
    this.method = 'online',
    this.status = 'paid',
    this.paymentId,
    this.message,
    this.errorMessage,
  });

  factory VerifyTipResult.fromJson(Map<String, dynamic> json) {
    final isSuccess = json['success'] == true;
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : <String, dynamic>{};

    return VerifyTipResult(
      isSuccess: isSuccess,
      rideId: data['rideId']?.toString(),
      tipAmount: (data['tipAmount'] as num?)?.toDouble() ?? 0.0,
      method: data['method']?.toString() ?? 'online',
      status: data['status']?.toString() ?? 'paid',
      paymentId: data['paymentId']?.toString(),
      message: json['message']?.toString(),
      errorMessage: !isSuccess ? json['message']?.toString() : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'isSuccess': isSuccess,
    if (rideId != null) 'rideId': rideId,
    'tipAmount': tipAmount,
    'method': method,
    'status': status,
    if (paymentId != null) 'paymentId': paymentId,
    if (message != null) 'message': message,
    if (errorMessage != null) 'errorMessage': errorMessage,
  };
}

