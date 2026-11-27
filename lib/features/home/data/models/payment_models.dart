class PaymentConstants {
  /// Public Razorpay Key ID fallback (from env/*.json → RAZORPAY_KEY_ID), used only if the
  /// backend order response omits keyId. The key_secret always stays on the backend.
  static const String fallbackRazorpayKeyId = String.fromEnvironment('RAZORPAY_KEY_ID');
}

double _parseDouble(dynamic value, [double fallback = 0.0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim()) ?? fallback;
  return fallback;
}

double? _parseNullableDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

int _parseInt(dynamic value, [int fallback = 0]) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

Map<String, dynamic> _asMap(dynamic raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) return Map<String, dynamic>.from(raw);
  return <String, dynamic>{};
}

double _parseRupeeAmount(Map<String, dynamic> json) {
  final inRupees = _parseNullableDouble(json['amountInRupees']);
  if (inRupees != null) return inRupees;
  final paiseVal = _parseNullableDouble(json['amountInPaise'] ?? json['amountPaise']);
  final rawAmount = _parseNullableDouble(json['amount']);
  if (paiseVal != null && rawAmount != null && rawAmount == paiseVal) {
    return rawAmount / 100.0;
  }
  return rawAmount ?? 0.0;
}

class RazorpayPrefillModel {
  final String name;
  final String email;
  final String contact;

  const RazorpayPrefillModel({
    this.name = '',
    this.email = '',
    this.contact = '',
  });

  factory RazorpayPrefillModel.fromJson(Map<String, dynamic> json) {
    return RazorpayPrefillModel(
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      contact: json['contact']?.toString() ?? '',
    );
  }
}

class RazorpayOrderModel {
  final String orderId;
  final int amount; // amount in paise (e.g. 180.50 -> 18050)
  final double amountInRupees;
  final String currency;
  final String keyId;
  final String? receipt;
  final String? purpose;
  final String? actorRole;
  final String? rideId;
  final String? planId;
  final String? vehicleId;
  final String? status;
  final RazorpayPrefillModel? prefill;

  const RazorpayOrderModel({
    required this.orderId,
    required this.amount,
    required this.amountInRupees,
    required this.currency,
    required this.keyId,
    this.receipt,
    this.purpose,
    this.actorRole,
    this.rideId,
    this.planId,
    this.vehicleId,
    this.status,
    this.prefill,
  });

  factory RazorpayOrderModel.fromJson(Map<String, dynamic> json) {
    final paise = _parseInt(json['amount']);
    final rupees = _parseNullableDouble(json['amountInRupees']) ?? (paise / 100.0);
    final prefillRaw = json['prefill'];

    return RazorpayOrderModel(
      orderId: json['orderId']?.toString() ?? json['id']?.toString() ?? '',
      amount: paise,
      amountInRupees: rupees,
      currency: json['currency']?.toString() ?? 'INR',
      keyId: json['keyId']?.toString() ?? '',
      receipt: json['receipt']?.toString(),
      purpose: json['purpose']?.toString(),
      actorRole: json['actorRole']?.toString(),
      rideId: json['rideId']?.toString(),
      planId: json['planId']?.toString(),
      vehicleId: json['vehicleId']?.toString(),
      status: json['status']?.toString(),
      prefill: prefillRaw is Map ? RazorpayPrefillModel.fromJson(_asMap(prefillRaw)) : null,
    );
  }
}

class RazorpayVerifyResponse {
  final bool alreadyProcessed;
  final String orderId;
  final String transactionId;
  final String paymentId;
  final String status;
  final String? purpose;
  final String? actorRole;
  final String currency;
  final double amount;
  final String? rideId;
  final String? paymentMethod;
  final double? amountAdded;
  final double? newBalance;
  final String? message;

  const RazorpayVerifyResponse({
    this.alreadyProcessed = false,
    this.orderId = '',
    required this.transactionId,
    this.paymentId = '',
    required this.status,
    this.purpose,
    this.actorRole,
    this.currency = 'INR',
    this.amount = 0.0,
    this.rideId,
    this.paymentMethod,
    this.amountAdded,
    this.newBalance,
    this.message,
  });

  factory RazorpayVerifyResponse.fromJson(Map<String, dynamic> json, {String? rootMessage}) {
    final paymentId = json['paymentId']?.toString() ?? '';
    final transactionId = json['transactionId']?.toString() ?? paymentId;

    return RazorpayVerifyResponse(
      alreadyProcessed: json['alreadyProcessed'] == true,
      orderId: json['orderId']?.toString() ?? '',
      transactionId: transactionId,
      paymentId: paymentId.isNotEmpty ? paymentId : transactionId,
      status: json['status']?.toString() ?? 'PAID',
      purpose: json['purpose']?.toString(),
      actorRole: json['actorRole']?.toString(),
      currency: json['currency']?.toString() ?? 'INR',
      amount: _parseDouble(json['amount']),
      rideId: json['rideId']?.toString(),
      paymentMethod: json['paymentMethod']?.toString(),
      amountAdded: _parseNullableDouble(json['amountAdded']),
      newBalance: _parseNullableDouble(json['newBalance']),
      message: rootMessage ?? json['message']?.toString(),
    );
  }
}

class PendingDueItemModel {
  final String id;
  final String? rideId;
  final String? rideNumber;
  final double amount;
  final double baseFee;
  final double waitingCharge;
  final String reason;
  final String createdAt;

  const PendingDueItemModel({
    required this.id,
    this.rideId,
    this.rideNumber,
    required this.amount,
    this.baseFee = 0.0,
    this.waitingCharge = 0.0,
    this.reason = 'Ride cancellation fee',
    this.createdAt = '',
  });

  factory PendingDueItemModel.fromJson(Map<String, dynamic> json) {
    final amt = _parseDouble(json['amount']);
    return PendingDueItemModel(
      id: json['id']?.toString() ?? '',
      rideId: json['rideId']?.toString() ?? json['ride_id']?.toString(),
      rideNumber: json['rideNumber']?.toString() ?? json['ride_number']?.toString(),
      amount: amt,
      baseFee: _parseDouble(json['baseFee'] ?? json['base_fee'], amt),
      waitingCharge: _parseDouble(json['waitingCharge'] ?? json['waiting_charge']),
      reason: json['reason']?.toString() ?? 'Ride cancellation fee',
      createdAt: json['createdAt']?.toString() ?? json['created_at']?.toString() ?? '',
    );
  }
}

class WalletBalanceModel {
  final double balance;
  final double pendingDues;
  final bool canPayDuesWithWallet;
  final List<PendingDueItemModel> pendingDuesItems;
  final String currency;
  final double? totalCredited;
  final double? totalDebited;
  final String? updatedAt;

  const WalletBalanceModel({
    required this.balance,
    this.pendingDues = 0.0,
    this.canPayDuesWithWallet = false,
    this.pendingDuesItems = const [],
    this.currency = 'INR',
    this.totalCredited,
    this.totalDebited,
    this.updatedAt,
  });

  bool get hasPendingDues => pendingDues > 0;

  factory WalletBalanceModel.fromJson(Map<String, dynamic> json) {
    final nested = json['wallet'] is Map ? _asMap(json['wallet']) : json;
    final bal = _parseDouble(
      nested['balance'] ??
          nested['walletBalance'] ??
          nested['availableBalance'] ??
          nested['currentBalance'] ??
          nested['amount'],
    );
    final dues = _parseDouble(
      nested['pendingDues'] ?? nested['pendingCancellationDues'] ?? nested['amountDue'],
    );
    final rawItems = nested['pendingDuesItems'] ?? nested['items'];
    final parsedItems = rawItems is List
        ? rawItems
            .whereType<Map>()
            .map((e) => PendingDueItemModel.fromJson(_asMap(e)))
            .toList()
        : const <PendingDueItemModel>[];

    return WalletBalanceModel(
      balance: bal,
      pendingDues: dues,
      canPayDuesWithWallet: nested['canPayDuesWithWallet'] == true || (dues > 0 && bal >= dues),
      pendingDuesItems: parsedItems,
      currency: nested['currency']?.toString() ?? 'INR',
      totalCredited: _parseNullableDouble(nested['totalCredited'] ?? nested['totalAdded']),
      totalDebited: _parseNullableDouble(nested['totalDebited'] ?? nested['totalSpent']),
      updatedAt: nested['updatedAt']?.toString() ?? nested['updated_at']?.toString(),
    );
  }
}

class WalletTransactionModel {
  final String id;
  final String type;
  final double amount;
  final String currency;
  final double? balanceAfter;
  final String description;
  final String? orderId;
  final String? paymentId;
  final String? rideId;
  final String status;
  final String createdAt;

  const WalletTransactionModel({
    required this.id,
    required this.type,
    required this.amount,
    this.currency = 'INR',
    this.balanceAfter,
    required this.description,
    this.orderId,
    this.paymentId,
    this.rideId,
    required this.status,
    required this.createdAt,
  });

  bool get isCredit {
    final normalized = type.trim().toLowerCase();
    return normalized.contains('credit') ||
        normalized.contains('topup') ||
        normalized.contains('top_up') ||
        normalized.contains('add') ||
        normalized.contains('refund') ||
        normalized.contains('cashback') ||
        normalized == 'cr';
  }

  factory WalletTransactionModel.fromJson(Map<String, dynamic> json) {
    final rawType = json['type']?.toString() ??
        json['transactionType']?.toString() ??
        json['entryType']?.toString() ??
        json['direction']?.toString() ??
        'credit';

    return WalletTransactionModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? json['transactionId']?.toString() ?? '',
      type: rawType,
      amount: _parseDouble(json['amount'] ?? json['value']).abs(),
      currency: json['currency']?.toString() ?? 'INR',
      balanceAfter: _parseNullableDouble(json['balanceAfter'] ?? json['newBalance'] ?? json['closingBalance']),
      description: json['description']?.toString() ??
          json['title']?.toString() ??
          json['reason']?.toString() ??
          json['purpose']?.toString() ??
          json['narration']?.toString() ??
          'Wallet Transaction',
      orderId: json['orderId']?.toString() ?? json['razorpayOrderId']?.toString(),
      paymentId: json['paymentId']?.toString() ?? json['razorpayPaymentId']?.toString(),
      rideId: json['rideId']?.toString(),
      status: json['status']?.toString() ?? 'COMPLETED',
      createdAt: json['createdAt']?.toString() ?? json['created_at']?.toString() ?? json['timestamp']?.toString() ?? '',
    );
  }
}

class WalletTransactionsResponse {
  final List<WalletTransactionModel> transactions;
  final int currentPage;
  final int totalPages;
  final int totalCount;
  final double? balance;

  const WalletTransactionsResponse({
    required this.transactions,
    this.currentPage = 1,
    this.totalPages = 1,
    this.totalCount = 0,
    this.balance,
  });

  factory WalletTransactionsResponse.fromJson(dynamic raw) {
    List rawList = [];
    Map<String, dynamic> pagination = {};
    double? parsedBalance;

    if (raw is List) {
      rawList = raw;
    } else if (raw is Map) {
      final root = _asMap(raw);
      final data = root['data'];
      final container = data is Map ? _asMap(data) : root;

      parsedBalance = _parseNullableDouble(container['balance'] ?? container['walletBalance']);

      if (data is List) {
        rawList = data;
      } else if (container['transactions'] is List) {
        rawList = container['transactions'] as List;
      } else if (container['ledger'] is List) {
        rawList = container['ledger'] as List;
      } else if (container['items'] is List) {
        rawList = container['items'] as List;
      } else if (container['history'] is List) {
        rawList = container['history'] as List;
      }

      if (container['pagination'] is Map) {
        pagination = _asMap(container['pagination']);
      } else if (root['pagination'] is Map) {
        pagination = _asMap(root['pagination']);
      } else {
        pagination = container;
      }
    }

    final parsed = rawList.whereType<Map>().map((e) => WalletTransactionModel.fromJson(_asMap(e))).toList();

    return WalletTransactionsResponse(
      transactions: parsed,
      currentPage: _parseInt(pagination['currentPage'] ?? pagination['page'], 1),
      totalPages: _parseInt(pagination['totalPages'] ?? pagination['pages'], 1),
      totalCount: _parseInt(pagination['total'] ?? pagination['totalCount'] ?? pagination['totalItems'], parsed.length),
      balance: parsedBalance,
    );
  }
}

class PaymentStatusModel {
  final String orderId;
  final String paymentId;
  final String transactionId;
  final String status;
  final String? purpose;
  final String currency;
  final double amount;
  final String? rideId;
  final String? paymentMethod;
  final String? receipt;
  final String? createdAt;
  final String? updatedAt;

  const PaymentStatusModel({
    required this.orderId,
    this.paymentId = '',
    this.transactionId = '',
    required this.status,
    this.purpose,
    this.currency = 'INR',
    this.amount = 0.0,
    this.rideId,
    this.paymentMethod,
    this.receipt,
    this.createdAt,
    this.updatedAt,
  });

  factory PaymentStatusModel.fromJson(Map<String, dynamic> json) {
    final amountInRupees = _parseRupeeAmount(json);
    final paymentId = json['paymentId']?.toString() ?? json['razorpayPaymentId']?.toString() ?? '';
    final transactionId = json['transactionId']?.toString() ?? paymentId;

    return PaymentStatusModel(
      orderId: json['orderId']?.toString() ?? json['razorpayOrderId']?.toString() ?? '',
      paymentId: paymentId,
      transactionId: transactionId,
      status: json['status']?.toString() ?? 'unknown',
      purpose: json['purpose']?.toString(),
      currency: json['currency']?.toString() ?? 'INR',
      amount: amountInRupees,
      rideId: json['rideId']?.toString(),
      paymentMethod: json['paymentMethod']?.toString(),
      receipt: json['receipt']?.toString(),
      createdAt: json['createdAt']?.toString() ?? json['created_at']?.toString(),
      updatedAt: json['updatedAt']?.toString() ?? json['updated_at']?.toString(),
    );
  }
}

class PaymentHistoryItemModel {
  final String id;
  final String orderId;
  final String paymentId;
  final String transactionId;
  final double amount;
  final String currency;
  final String status;
  final String purpose;
  final String paymentMethod;
  final String? rideId;
  final String? refundId;
  final String? refundStatus;
  final double? refundAmount;
  final String? description;
  final String createdAt;

  const PaymentHistoryItemModel({
    required this.id,
    required this.orderId,
    required this.paymentId,
    required this.transactionId,
    required this.amount,
    this.currency = 'INR',
    required this.status,
    required this.purpose,
    required this.paymentMethod,
    this.rideId,
    this.refundId,
    this.refundStatus,
    this.refundAmount,
    this.description,
    required this.createdAt,
  });

  bool get isPaid {
    final s = status.trim().toLowerCase();
    return s == 'paid' || s == 'captured' || s == 'completed' || s == 'success' || s == 'succeeded';
  }

  bool get isRefunded {
    final s = status.trim().toLowerCase();
    final rs = (refundStatus ?? '').trim().toLowerCase();
    return s.contains('refund') || rs == 'processed' || (refundId != null && refundId!.isNotEmpty);
  }

  bool get canRequestRefund => isPaid && !isRefunded && orderId.isNotEmpty;

  String get displayPurpose {
    switch (purpose.trim().toLowerCase()) {
      case 'ride_payment':
        return 'Ride Fare Payment';
      case 'wallet_topup':
        return 'Wallet Top-Up';
      default:
        if (purpose.trim().isNotEmpty) {
          return purpose.replaceAll('_', ' ');
        }
        return description?.isNotEmpty == true ? description! : 'Payment';
    }
  }

  factory PaymentHistoryItemModel.fromJson(Map<String, dynamic> json) {
    final paymentId = json['paymentId']?.toString() ?? json['razorpayPaymentId']?.toString() ?? '';
    final transactionId = json['transactionId']?.toString() ?? paymentId;
    final amountVal = _parseRupeeAmount(json);

    return PaymentHistoryItemModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? json['orderId']?.toString() ?? '',
      orderId: json['orderId']?.toString() ?? json['razorpayOrderId']?.toString() ?? '',
      paymentId: paymentId,
      transactionId: transactionId,
      amount: amountVal,
      currency: json['currency']?.toString() ?? 'INR',
      status: json['status']?.toString() ?? 'created',
      purpose: json['purpose']?.toString() ?? '',
      paymentMethod: json['paymentMethod']?.toString() ?? 'razorpay',
      rideId: json['rideId']?.toString(),
      refundId: json['refundId']?.toString(),
      refundStatus: json['refundStatus']?.toString(),
      refundAmount: _parseNullableDouble(json['refundAmount']),
      description: json['description']?.toString() ?? json['reason']?.toString(),
      createdAt: json['createdAt']?.toString() ?? json['created_at']?.toString() ?? '',
    );
  }
}

class PaymentHistoryResponse {
  final List<PaymentHistoryItemModel> payments;
  final int currentPage;
  final int totalPages;
  final int totalCount;
  final int limit;

  const PaymentHistoryResponse({
    required this.payments,
    this.currentPage = 1,
    this.totalPages = 1,
    this.totalCount = 0,
    this.limit = 20,
  });

  factory PaymentHistoryResponse.fromJson(dynamic raw) {
    List rawList = [];
    Map<String, dynamic> pagination = {};

    if (raw is List) {
      rawList = raw;
    } else if (raw is Map) {
      final root = _asMap(raw);
      final data = root['data'];
      final container = data is Map ? _asMap(data) : root;

      if (data is List) {
        rawList = data;
      } else if (container['payments'] is List) {
        rawList = container['payments'] as List;
      } else if (container['history'] is List) {
        rawList = container['history'] as List;
      } else if (container['transactions'] is List) {
        rawList = container['transactions'] as List;
      } else if (container['items'] is List) {
        rawList = container['items'] as List;
      }

      if (container['pagination'] is Map) {
        pagination = _asMap(container['pagination']);
      } else if (root['pagination'] is Map) {
        pagination = _asMap(root['pagination']);
      } else {
        pagination = container;
      }
    }

    final parsed = rawList.whereType<Map>().map((e) => PaymentHistoryItemModel.fromJson(_asMap(e))).toList();

    return PaymentHistoryResponse(
      payments: parsed,
      currentPage: _parseInt(pagination['currentPage'] ?? pagination['page'], 1),
      totalPages: _parseInt(pagination['totalPages'] ?? pagination['pages'], 1),
      totalCount: _parseInt(pagination['total'] ?? pagination['totalCount'] ?? pagination['totalItems'], parsed.length),
      limit: _parseInt(pagination['limit'], 20),
    );
  }
}

class RazorpayRefundResponse {
  final String refundId;
  final String paymentId;
  final String orderId;
  final double amount;
  final String currency;
  final String status;
  final String? reason;
  final String? message;

  const RazorpayRefundResponse({
    required this.refundId,
    required this.paymentId,
    required this.orderId,
    required this.amount,
    this.currency = 'INR',
    required this.status,
    this.reason,
    this.message,
  });

  factory RazorpayRefundResponse.fromJson(Map<String, dynamic> json, {String? rootMessage}) {
    return RazorpayRefundResponse(
      refundId: json['refundId']?.toString() ?? json['id']?.toString() ?? '',
      paymentId: json['paymentId']?.toString() ?? '',
      orderId: json['orderId']?.toString() ?? '',
      amount: _parseDouble(json['amount']),
      currency: json['currency']?.toString() ?? 'INR',
      status: json['status']?.toString() ?? 'processed',
      reason: json['reason']?.toString(),
      message: rootMessage ?? json['message']?.toString(),
    );
  }
}
