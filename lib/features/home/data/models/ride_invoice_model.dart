import '../../../../core/constants/api_endpoints.dart';

class InvoiceTripDetails {
  final String pickupAddress;
  final String dropAddress;
  final double distanceKm;
  final int durationMins;
  final String vehicleType;

  const InvoiceTripDetails({
    required this.pickupAddress,
    required this.dropAddress,
    this.distanceKm = 0.0,
    this.durationMins = 0,
    this.vehicleType = 'Ride',
  });

  factory InvoiceTripDetails.fromJson(Map<String, dynamic> json) {
    return InvoiceTripDetails(
      pickupAddress: json['pickupAddress']?.toString() ??
          json['pickup']?.toString() ??
          json['pickupLocation']?.toString() ??
          '',
      dropAddress: json['dropAddress']?.toString() ??
          json['drop']?.toString() ??
          json['dropLocation']?.toString() ??
          '',
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ??
          (json['distance'] as num?)?.toDouble() ??
          0.0,
      durationMins: (json['durationMins'] as num?)?.toInt() ??
          (json['durationMinutes'] as num?)?.toInt() ??
          (json['duration_minutes'] as num?)?.toInt() ??
          (json['duration'] as num?)?.toInt() ??
          0,
      vehicleType: json['vehicleType']?.toString() ??
          json['rideType']?.toString() ??
          'Ride',
    );
  }

  Map<String, dynamic> toJson() => {
    'pickupAddress': pickupAddress,
    'dropAddress': dropAddress,
    'distanceKm': distanceKm,
    'durationMins': durationMins,
    'vehicleType': vehicleType,
  };
}

class InvoiceLineItem {
  final String label;
  final double amount;
  final bool isDiscount;

  const InvoiceLineItem({
    required this.label,
    required this.amount,
    this.isDiscount = false,
  });

  factory InvoiceLineItem.fromJson(Map<String, dynamic> json) {
    final amt = (json['amount'] as num?)?.toDouble() ?? 0.0;
    final isDisc = json['isDiscount'] == true ||
        json['type'] == 'discount' ||
        amt < 0;

    return InvoiceLineItem(
      label: json['label']?.toString() ??
          json['item']?.toString() ??
          json['title']?.toString() ??
          json['description']?.toString() ??
          'Fare Component',
      amount: amt.abs(),
      isDiscount: isDisc,
    );
  }

  Map<String, dynamic> toJson() => {
    'label': label,
    'amount': amount,
    'isDiscount': isDiscount,
  };
}

class InvoiceGstDetails {
  final double cgstRate;
  final double cgstAmount;
  final double sgstRate;
  final double sgstAmount;
  final double totalGst;

  const InvoiceGstDetails({
    this.cgstRate = 2.5,
    this.cgstAmount = 0.0,
    this.sgstRate = 2.5,
    this.sgstAmount = 0.0,
    this.totalGst = 0.0,
  });

  factory InvoiceGstDetails.fromJson(Map<String, dynamic> json) {
    double parseRate(dynamic v, double fallback) {
      if (v is num) return v.toDouble();
      if (v is String) {
        final cleaned = v.replaceAll('%', '').trim();
        return double.tryParse(cleaned) ?? fallback;
      }
      return fallback;
    }

    double parseAmt(dynamic v) {
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v.replaceAll(RegExp(r'[^0-9.\-]'), '')) ?? 0.0;
      return 0.0;
    }

    final cgstAmt = parseAmt(json['cgstAmount'] ?? json['cgst']);
    final sgstAmt = parseAmt(json['sgstAmount'] ?? json['sgst']);
    final totGst = json['totalGst'] != null || json['total'] != null
        ? parseAmt(json['totalGst'] ?? json['total'])
        : (cgstAmt + sgstAmt);

    final defaultRate = totGst > 0 ? 2.5 : 0.0;
    return InvoiceGstDetails(
      cgstRate: parseRate(json['cgstRate'], defaultRate),
      cgstAmount: cgstAmt,
      sgstRate: parseRate(json['sgstRate'], defaultRate),
      sgstAmount: sgstAmt,
      totalGst: totGst,
    );
  }

  Map<String, dynamic> toJson() => {
    'cgstRate': cgstRate,
    'cgstAmount': cgstAmount,
    'sgstRate': sgstRate,
    'sgstAmount': sgstAmount,
    'totalGst': totalGst,
  };
}

class InvoicePaymentDetails {
  final String method;
  final String status;
  final String? transactionId;

  const InvoicePaymentDetails({
    this.method = 'Cash',
    this.status = 'PAID',
    this.transactionId,
  });

  factory InvoicePaymentDetails.fromJson(Map<String, dynamic> json) {
    return InvoicePaymentDetails(
      method: json['method']?.toString() ??
          json['paymentMethod']?.toString() ??
          'Cash',
      status: json['status']?.toString().toUpperCase() ?? 'PAID',
      transactionId: json['transactionId']?.toString() ??
          json['reference']?.toString() ??
          json['orderId']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'method': method,
    'status': status,
    'transactionId': transactionId,
  };
}

class InvoiceDriverDetails {
  final String name;
  final String vehicleModel;
  final String vehiclePlate;

  const InvoiceDriverDetails({
    this.name = 'Captain',
    this.vehicleModel = 'Standard Vehicle',
    this.vehiclePlate = '',
  });

  factory InvoiceDriverDetails.fromJson(Map<String, dynamic> json) {
    return InvoiceDriverDetails(
      name: json['name']?.toString() ??
          json['driverName']?.toString() ??
          json['captainName']?.toString() ??
          'Captain',
      vehicleModel: json['vehicleModel']?.toString() ??
          json['model']?.toString() ??
          'Standard Vehicle',
      vehiclePlate: json['vehiclePlate']?.toString() ??
          json['vehicleNumber']?.toString() ??
          json['vehicle_number']?.toString() ??
          json['licensePlate']?.toString() ??
          json['plateNumber']?.toString() ??
          '',
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'vehicleModel': vehicleModel,
    'vehiclePlate': vehiclePlate,
  };
}

class InvoiceCompanyDetails {
  final String name;
  final String gstin;
  final String address;
  final String email;

  const InvoiceCompanyDetails({
    this.name = 'Ridonova Mobility Technologies Pvt. Ltd.',
    this.gstin = '07AAAAA0000A1Z5',
    this.address = 'New Delhi, Delhi 110001, India',
    this.email = 'support@ridonova.in',
  });

  factory InvoiceCompanyDetails.fromJson(Map<String, dynamic> json) {
    return InvoiceCompanyDetails(
      name: json['name']?.toString() ??
          'Ridonova Mobility Technologies Pvt. Ltd.',
      gstin: json['gstin']?.toString() ?? '07AAAAA0000A1Z5',
      address: json['address']?.toString() ?? 'New Delhi, Delhi 110001, India',
      email: json['email']?.toString() ?? 'support@ridonova.in',
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'gstin': gstin,
    'address': address,
    'email': email,
  };
}

class RideInvoiceModel {
  final String rideId;
  final String invoiceNumber;
  final String invoiceDate;
  final InvoiceTripDetails trip;
  final List<InvoiceLineItem> lines;
  final double subtotal;
  final InvoiceGstDetails gst;
  final double tip;
  final double grandTotal;
  final InvoicePaymentDetails payment;
  final InvoiceDriverDetails driver;
  final InvoiceCompanyDetails company;
  final String htmlUrl;

  const RideInvoiceModel({
    required this.rideId,
    required this.invoiceNumber,
    required this.invoiceDate,
    required this.trip,
    required this.lines,
    required this.subtotal,
    required this.gst,
    this.tip = 0.0,
    required this.grandTotal,
    required this.payment,
    required this.driver,
    required this.company,
    this.htmlUrl = '',
  });

  factory RideInvoiceModel.fromJson(Map<String, dynamic> json, {String? fallbackRideId}) {
    final root = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : (json['invoice'] is Map<String, dynamic>
            ? json['invoice'] as Map<String, dynamic>
            : json);

    final resolvedRideId = root['rideId']?.toString() ??
        root['tripId']?.toString() ??
        root['id']?.toString() ??
        fallbackRideId ??
        '';

    final invoiceNumber = root['invoiceNumber']?.toString() ??
        root['invoiceNo']?.toString() ??
        'INV-${resolvedRideId.isNotEmpty ? resolvedRideId : "RECEIPT"}';

    final invoiceDate = root['invoiceDate']?.toString() ??
        root['date']?.toString() ??
        root['createdAt']?.toString() ??
        '';

    // Trip Details
    final tripMap = root['trip'] is Map<String, dynamic>
        ? root['trip'] as Map<String, dynamic>
        : root;
    final trip = InvoiceTripDetails.fromJson(tripMap);

    // Line items
    final List<InvoiceLineItem> lines = [];
    if (root['lines'] is List) {
      for (final item in root['lines'] as List) {
        if (item is Map<String, dynamic>) {
          lines.add(InvoiceLineItem.fromJson(item));
        }
      }
    }

    // Fallback line items if lines array was not provided directly
    if (lines.isEmpty) {
      if (root['baseFare'] != null) {
        lines.add(InvoiceLineItem(
          label: 'Base Fare',
          amount: (root['baseFare'] as num).toDouble(),
        ));
      }
      if (root['distanceFare'] != null) {
        lines.add(InvoiceLineItem(
          label: 'Distance Fare',
          amount: (root['distanceFare'] as num).toDouble(),
        ));
      }
      if (root['timeFare'] != null) {
        lines.add(InvoiceLineItem(
          label: 'Time Fare',
          amount: (root['timeFare'] as num).toDouble(),
        ));
      }
      if (root['discount'] != null && (root['discount'] as num) > 0) {
        lines.add(InvoiceLineItem(
          label: 'Coupon Discount',
          amount: (root['discount'] as num).toDouble(),
          isDiscount: true,
        ));
      }
      if (lines.isEmpty) {
        final total = (root['grandTotal'] as num?)?.toDouble() ??
            (root['fare'] as num?)?.toDouble() ??
            (root['amount'] as num?)?.toDouble() ??
            0.0;
        if (total > 0) {
          lines.add(InvoiceLineItem(
            label: 'Trip Fare',
            amount: (total / 1.05),
          ));
        }
      }
    }

    final calculatedLinesSubtotal = lines.fold<double>(
      0.0,
      (sum, item) => item.isDiscount ? sum - item.amount : sum + item.amount,
    );

    // Resolve vehicle type early so Auto rides are strictly 0% GST exempt
    final driverMapPre = root['driver'] is Map<String, dynamic>
        ? root['driver'] as Map<String, dynamic>
        : (root['captain'] is Map<String, dynamic>
            ? root['captain'] as Map<String, dynamic>
            : root);
    final vehicleTypeRaw = (driverMapPre['vehicleType'] ??
            driverMapPre['vehicle_type'] ??
            root['vehicleType'] ??
            root['vehicle_type'] ??
            '')
        .toString()
        .toLowerCase();
    final isAutoRide = vehicleTypeRaw.contains('auto') || vehicleTypeRaw.contains('rickshaw');

    final rawFareFallback = (root['fare'] as num?)?.toDouble() ??
        (root['grandTotal'] as num?)?.toDouble() ??
        0.0;
    final subtotal = (root['subtotal'] as num?)?.toDouble() ??
        (calculatedLinesSubtotal > 0
            ? calculatedLinesSubtotal
            : (isAutoRide ? rawFareFallback : (rawFareFallback / 1.05)));

    // GST Breakdown (0% exempt for Auto rides)
    final gstMap = root['gst'] is Map<String, dynamic>
        ? root['gst'] as Map<String, dynamic>
        : (root.containsKey('cgstAmount') || root.containsKey('totalGst') ? root : <String, dynamic>{});
    InvoiceGstDetails gst = isAutoRide
        ? const InvoiceGstDetails(cgstRate: 0.0, cgstAmount: 0.0, sgstRate: 0.0, sgstAmount: 0.0, totalGst: 0.0)
        : InvoiceGstDetails.fromJson(gstMap);
    if (!isAutoRide && gst.totalGst == 0 && subtotal > 0 && root['gst'] == null && !root.containsKey('totalGst')) {
      final gstVal = subtotal * 0.05;
      gst = InvoiceGstDetails(
        cgstRate: 2.5,
        cgstAmount: gstVal / 2,
        sgstRate: 2.5,
        sgstAmount: gstVal / 2,
        totalGst: gstVal,
      );
    }

    final tip = (root['tip'] as num?)?.toDouble() ?? 0.0;

    final grandTotal = (root['grandTotal'] as num?)?.toDouble() ??
        (root['total'] as num?)?.toDouble() ??
        (root['fare'] as num?)?.toDouble() ??
        (subtotal + gst.totalGst + tip);

    // Payment details
    final paymentMap = root['payment'] is Map<String, dynamic>
        ? root['payment'] as Map<String, dynamic>
        : root;
    final payment = InvoicePaymentDetails.fromJson(paymentMap);

    // Driver details
    final driverMap = root['driver'] is Map<String, dynamic>
        ? root['driver'] as Map<String, dynamic>
        : (root['captain'] is Map<String, dynamic>
            ? root['captain'] as Map<String, dynamic>
            : root);
    final driver = InvoiceDriverDetails.fromJson(driverMap);

    // Company details
    final companyMap = root['company'] is Map<String, dynamic>
        ? root['company'] as Map<String, dynamic>
        : <String, dynamic>{};
    final company = InvoiceCompanyDetails.fromJson(companyMap);

    final htmlUrl = root['htmlUrl']?.toString() ??
        root['invoiceHtmlUrl']?.toString() ??
        ApiEndpoints.riderInvoiceHtml(resolvedRideId);

    return RideInvoiceModel(
      rideId: resolvedRideId,
      invoiceNumber: invoiceNumber,
      invoiceDate: invoiceDate,
      trip: trip,
      lines: lines,
      subtotal: subtotal,
      gst: gst,
      tip: tip,
      grandTotal: grandTotal,
      payment: payment,
      driver: driver,
      company: company,
      htmlUrl: htmlUrl,
    );
  }

  Map<String, dynamic> toJson() => {
    'rideId': rideId,
    'invoiceNumber': invoiceNumber,
    'invoiceDate': invoiceDate,
    'trip': trip.toJson(),
    'lines': lines.map((l) => l.toJson()).toList(),
    'subtotal': subtotal,
    'gst': gst.toJson(),
    'tip': tip,
    'grandTotal': grandTotal,
    'payment': payment.toJson(),
    'driver': driver.toJson(),
    'company': company.toJson(),
    'htmlUrl': htmlUrl,
  };
}
