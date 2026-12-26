/// A completed ride whose captain reported that the fare was not received
class PendingRidePaymentModel {
  final String rideId;
  final String rideNumber;
  final double amount;
  final String driverName;
  final String dropAddress;

  const PendingRidePaymentModel({
    required this.rideId,
    required this.amount,
    this.rideNumber = '',
    this.driverName = 'Captain',
    this.dropAddress = '',
  });

  /// null when the response carries no pending payment
  static PendingRidePaymentModel? fromJson(dynamic json) {
    if (json is! Map) return null;
    final rideId = json['rideId']?.toString() ?? '';
    final amount = double.tryParse(json['amount']?.toString() ?? '') ?? 0;
    if (rideId.isEmpty || amount <= 0) return null;
    return PendingRidePaymentModel(
      rideId: rideId,
      amount: amount,
      rideNumber: json['rideNumber']?.toString() ?? '',
      driverName: json['driverName']?.toString() ?? 'Captain',
      dropAddress: json['dropAddress']?.toString() ?? '',
    );
  }
}
